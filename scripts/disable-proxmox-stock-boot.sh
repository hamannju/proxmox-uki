#!/bin/bash
# Helper to disable or restore Proxmox stock boot management hooks when
# migrating to UKI-only boot flows. Default action is to disable.

set -euo pipefail

log() {
  echo "[disable-proxmox-stock-boot] $*" >&2
}

require_root() {
  if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo "[disable-proxmox-stock-boot] ERROR: must be run as root" >&2
    exit 1
  fi
}

HOOK_PATH="/etc/kernel/postinst.d/zz-proxmox-boot"
DISABLED_DIR="/etc/kernel/postinst.d.disabled"
DISABLED_HOOK="${DISABLED_DIR}/zz-proxmox-boot"
HOOK_STUB_CONTENT='#!/bin/sh\n# Stubbed by proxmox-uki migration; UKI hook handles ESP sync.\nexit 0\n'

PBT_ORIG="/usr/sbin/proxmox-boot-tool"
PBT_DIVERT="/usr/sbin/proxmox-boot-tool.real"
PBT_STUB_HEADER="# Stubbed by proxmox-uki migration to avoid legacy refresh calls"

usage() {
  cat <<USAGE
Usage: $0 [--restore|--status]
  (no args)  Disable stock hooks and install stubs
  --restore  Re-enable stock hooks and remove stubs
  --status   Report whether hooks are disabled
USAGE
}

status() {
  local hook_state="active"
  local pbt_state="active"

  if [ -f "$HOOK_PATH" ]; then
    if grep -q 'proxmox-uki migration' "$HOOK_PATH" 2>/dev/null; then
      hook_state="stubbed"
    fi
  elif [ -f "$DISABLED_HOOK" ]; then
    hook_state="disabled"
  else
    hook_state="missing"
  fi

  if [ -f "$PBT_ORIG" ]; then
    if head -n1 "$PBT_ORIG" 2>/dev/null | grep -q "$PBT_STUB_HEADER"; then
      pbt_state="stubbed"
    fi
  elif [ -f "$PBT_DIVERT" ]; then
    pbt_state="diverted"
  else
    pbt_state="missing"
  fi

  echo "zz-proxmox-boot: $hook_state"
  echo "proxmox-boot-tool: $pbt_state"
}

disable_hook() {
  if [ -f "$HOOK_PATH" ] && ! grep -q 'proxmox-uki migration' "$HOOK_PATH"; then
    mkdir -p "$DISABLED_DIR"
    mv "$HOOK_PATH" "$DISABLED_HOOK"
    log "Moved $HOOK_PATH to $DISABLED_HOOK"
  fi
  if [ ! -f "$HOOK_PATH" ]; then
    printf '%b' "$HOOK_STUB_CONTENT" > "$HOOK_PATH"
    chmod 0755 "$HOOK_PATH"
    log "Installed stub at $HOOK_PATH"
  fi
}

enable_hook() {
  if [ -f "$HOOK_PATH" ] && grep -q 'proxmox-uki migration' "$HOOK_PATH"; then
    rm -f "$HOOK_PATH"
    log "Removed stub at $HOOK_PATH"
  fi
  if [ -f "$DISABLED_HOOK" ]; then
    mv "$DISABLED_HOOK" "$HOOK_PATH"
    log "Restored original hook to $HOOK_PATH"
  fi
}

disable_proxmox_boot_tool() {
  if [ -f "$PBT_ORIG" ] && ! head -n1 "$PBT_ORIG" 2>/dev/null | grep -q "$PBT_STUB_HEADER"; then
    dpkg-divert --quiet --local --rename --add --divert "$PBT_DIVERT" "$PBT_ORIG"
    log "Diverted proxmox-boot-tool to $PBT_DIVERT"
  fi
  cat <<'STUB' > "$PBT_ORIG"
# Stubbed by proxmox-uki migration to avoid legacy refresh calls
set -e
if [ "${1:-}" = "status" ]; then
  echo "proxmox-boot-tool stub active (UKI managed)"
  exit 0
fi
if [ "${1:-}" = "revert" ]; then
  echo "Use scripts/disable-proxmox-stock-boot.sh --restore to re-enable"
  exit 1
fi
echo "proxmox-boot-tool stub: legacy workflow disabled; UKI tooling in use" >&2
exit 0
STUB
  chmod 0755 "$PBT_ORIG"
  log "Installed proxmox-boot-tool stub at $PBT_ORIG"
}

enable_proxmox_boot_tool() {
  if [ -f "$PBT_ORIG" ] && head -n1 "$PBT_ORIG" 2>/dev/null | grep -q "$PBT_STUB_HEADER"; then
    rm -f "$PBT_ORIG"
    log "Removed proxmox-boot-tool stub"
  fi
  if [ -f "$PBT_DIVERT" ]; then
    dpkg-divert --quiet --local --rename --remove --divert "$PBT_DIVERT" "$PBT_ORIG"
    log "Restored proxmox-boot-tool original binary"
  fi
}

main() {
  case "${1:-}" in
    --restore)
      require_root
      enable_hook
      enable_proxmox_boot_tool
      ;;
    --status)
      status
      ;;
    --help|-h)
      usage
      ;;
    *)
      require_root
      disable_hook
      disable_proxmox_boot_tool
      ;;
  esac
}

main "$@"
