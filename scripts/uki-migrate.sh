#!/bin/bash
# Automates installation/uninstallation of the UKI boot workflow on Proxmox VE.
# Usage:
#   uki-migrate.sh install
#   uki-migrate.sh uninstall [--fast-initramfs]  # skips update-initramfs -u -k all
#   uki-migrate.sh status

set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT="${UKI_REPO_ROOT:-$(cd "${SCRIPT_DIR}/.." && pwd)}"
DISABLE_SCRIPT="${SCRIPT_DIR}/disable-proxmox-stock-boot.sh"
HOOK_SRC="${REPO_ROOT}/etc/kernel/postinst.d/50-uki-sync"
HOOK_DEST="/etc/kernel/postinst.d/50-uki-sync"
UKIFY_CONF_SRC="${REPO_ROOT}/etc/systemd/ukify.conf"
UKIFY_CONF_DEST="/etc/systemd/ukify.conf"
TPM_HELPER_SRC="${REPO_ROOT}/etc/initramfs-tools/scripts/local-top/90-tpm2-unseal"
TPM_HELPER_DEST="/etc/initramfs-tools/scripts/local-top/90-tpm2-unseal"
TPM_CONF_SRC="${REPO_ROOT}/etc/uki/tpm-unseal.conf.example"
TPM_CONF_DEST="/etc/uki/tpm-unseal.conf"
SECUREBOOT_DIR="/etc/kernel/secureboot"
SECUREBOOT_KEY="${SECUREBOOT_DIR}/db.key.pem"
SECUREBOOT_CERT="${SECUREBOOT_DIR}/db.crt.pem"
ESP_UUID_FILE="/etc/kernel/proxmox-boot-uuids"
DEFAULT_KERNEL_REGEX='^proxmox-kernel-.*-pve-signed$'

log() { echo "[uki-migrate] $*" >&2; }
warn() { echo "[uki-migrate] WARNING: $*" >&2; }
die() { log "ERROR: $*"; exit 1; }

require_root() {
  if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    die "Script must run as root"
  fi
}

require_cmd() {
  local cmd="$1"
  command -v "$cmd" >/dev/null 2>&1 || die "Required command '$cmd' not found"
}

install_file() {
  local src="$1" dest="$2" mode="$3" backup_suffix="$4"
  if [ ! -f "$src" ]; then
    die "Source file missing: $src"
  fi
  local dest_dir
  dest_dir=$(dirname "$dest")
  mkdir -p "$dest_dir"
  if [ -f "$dest" ] && ! cmp -s "$src" "$dest"; then
    local backup="${dest}${backup_suffix}"
    log "Backing up $dest to $backup"
    cp -p "$dest" "$backup"
  fi
  install -m "$mode" "$src" "$dest"
}

ensure_secureboot_keys() {
  mkdir -p "$SECUREBOOT_DIR"
  if [ -f "$SECUREBOOT_KEY" ] && [ -f "$SECUREBOOT_CERT" ]; then
    log "Secure Boot keys already present; reusing existing material"
    return
  fi
  log "Secure Boot keys missing; generating via 'ukify genkey'"
  ukify genkey --common-name "SecureBoot signing key on $(hostname -f 2>/dev/null || hostname)" || die "Failed to generate Secure Boot keys"
}

ensure_proxmox_esp_layout() {
  if [ ! -f "$ESP_UUID_FILE" ]; then
    warn "ESP UUID list $ESP_UUID_FILE missing; cannot pre-create /EFI/proxmox"
    return
  fi

  while read -r uuid; do
    uuid=${uuid%%#*}
    uuid=${uuid//[[:space:]]/}
    [ -n "$uuid" ] || continue

    local dev="/dev/disk/by-uuid/${uuid}"
    if [ ! -b "$dev" ]; then
      warn "ESP device for UUID ${uuid} not found; skipping"
      continue
    fi

    local mount_point="/run/uki-restore-${uuid}"
    mkdir -p "$mount_point"
    if ! mount -t vfat "$dev" "$mount_point"; then
      warn "Failed to mount ${dev}; skipping"
      rmdir "$mount_point"
      continue
    fi

    mkdir -p "${mount_point}/EFI/proxmox" "${mount_point}/loader/entries"

    umount "$mount_point"
    rmdir "$mount_point"
  done < "$ESP_UUID_FILE"
}

list_installed_kernels() {
  dpkg-query -W -f '${Package} ${Version}\n' 'proxmox-kernel-*-pve-signed' 2>/dev/null | \
    awk -v regex="$DEFAULT_KERNEL_REGEX" '$1 ~ regex { printf "%s-pve\n", $2 }'
}

regen_kernel_artifacts() {
  local version
  local found=0
  while read -r version; do
    [ -n "$version" ] || continue
    found=1
    log "Regenerating initramfs for kernel $version"
    update-initramfs -u -k "$version"
    log "Rebuilding UKI for kernel $version"
    "$HOOK_DEST" "$version"
  done < <(list_installed_kernels)
  if [ "$found" -eq 0 ]; then
    warn "No proxmox-kernel-*-pve-signed packages found; UKI build skipped"
  fi
}

install_mode() {
  if [ $# -ne 0 ]; then
    die "install command does not accept flags (got: $*)"
  fi

  require_root
  require_cmd ukify
  require_cmd sbsign
  require_cmd bootctl
  require_cmd proxmox-boot-tool
  require_cmd update-initramfs

  if [ ! -x "$DISABLE_SCRIPT" ]; then
    die "disable script missing at $DISABLE_SCRIPT"
  fi

  log "Disabling stock Proxmox boot hooks"
  "$DISABLE_SCRIPT"

  ensure_secureboot_keys

  local backup_suffix
  backup_suffix=".$(date +%Y%m%d%H%M%S).bak"

  install_file "$HOOK_SRC" "$HOOK_DEST" 0755 "$backup_suffix"
  install_file "$UKIFY_CONF_SRC" "$UKIFY_CONF_DEST" 0644 "$backup_suffix"

  if [ -x "$TPM_HELPER_SRC" ]; then
    install_file "$TPM_HELPER_SRC" "$TPM_HELPER_DEST" 0755 "$backup_suffix"
  else
    warn "TPM helper source missing at $TPM_HELPER_SRC"
  fi

  if [ -f "$TPM_CONF_SRC" ] && [ ! -f "$TPM_CONF_DEST" ]; then
    install -m 0640 "$TPM_CONF_SRC" "$TPM_CONF_DEST"
    log "Installed TPM config template at $TPM_CONF_DEST"
  fi

  regen_kernel_artifacts
  log "Install phase completed successfully"
}

uninstall_mode() {
  local fast_initramfs=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --fast-initramfs)
        fast_initramfs=1
        ;;
      *)
        die "Unknown uninstall flag: $1"
        ;;
    esac
    shift
  done

  require_root
  require_cmd proxmox-boot-tool
  require_cmd update-initramfs

  if [ -x "$DISABLE_SCRIPT" ]; then
    log "Restoring stock Proxmox boot hooks"
    "$DISABLE_SCRIPT" --restore
  else
    warn "disable script not found; skipping restoration"
  fi

  ensure_proxmox_esp_layout

  if [ -f "$HOOK_DEST" ]; then
    log "Removing UKI hook $HOOK_DEST"
    rm -f "$HOOK_DEST"
  fi

  if [ -f "$TPM_HELPER_DEST" ]; then
    log "Removing TPM helper $TPM_HELPER_DEST"
    rm -f "$TPM_HELPER_DEST"
  fi

  if [ -d /etc/initramfs-tools/scripts/local-top ] && [ -z "$(ls /etc/initramfs-tools/scripts/local-top 2>/dev/null)" ]; then
    rmdir /etc/initramfs-tools/scripts/local-top 2>/dev/null || true
  fi

  if [ "$fast_initramfs" -eq 0 ]; then
    log "Regenerating initramfs for all kernels to drop TPM helper"
    update-initramfs -u -k all
  else
    warn "Skipping initramfs regeneration; TPM helper may persist in existing images"
  fi

  log "Running proxmox-boot-tool refresh to republish legacy entries"
  proxmox-boot-tool refresh

  log "Uninstall phase completed; UKI artifacts on ESP are retained for fallback"
}

status_mode() {
  require_cmd proxmox-boot-tool
  require_cmd bootctl

  echo "Mode Summary:" >&2

  if [ -x "$DISABLE_SCRIPT" ]; then
    "$DISABLE_SCRIPT" --status
  else
    warn "disable script missing; cannot determine hook status"
  fi

  if [ -f "$HOOK_DEST" ]; then
    log "UKI hook present at $HOOK_DEST"
  else
    log "UKI hook not installed"
  fi

  if [ -f "$TPM_HELPER_DEST" ]; then
    log "TPM helper installed at $TPM_HELPER_DEST"
  else
    log "TPM helper not installed"
  fi

  local current_kernel
  current_kernel=$(uname -r)
  if lsinitramfs "/boot/initrd.img-${current_kernel}" 2>/dev/null | grep -q '90-tpm2-unseal'; then
    log "Initramfs for ${current_kernel} contains TPM helper"
  else
    log "Initramfs for ${current_kernel} lacks TPM helper"
  fi

  bootctl status --esp-path /efi >/dev/null 2>&1 || true
  bootctl status 2>&1 | sed 's/^/[bootctl] /'

  proxmox-boot-tool status 2>&1 | sed 's/^/[proxmox-boot-tool] /' || true
}

usage() {
  cat <<USAGE
Usage: $(basename "$0") <command> [options]

Commands:
  install                    Install UKI workflow; rebuild UKIs for all kernels.
  uninstall [--fast-initramfs]
                             Restore stock Proxmox boot tooling. Retains UKI artifacts.
  status                     Show current hook and bootloader state.
  help                       Show this message.
USAGE
}

main() {
  if [ $# -lt 1 ]; then
    usage
    exit 1
  fi

  local cmd="$1"
  shift

  case "$cmd" in
    install)
      install_mode "$@"
      ;;
    uninstall)
      uninstall_mode "$@"
      ;;
    status)
      status_mode "$@"
      ;;
    help|-h|--help)
      usage
      ;;
    *)
      usage
      exit 1
      ;;
  esac
}

main "$@"
