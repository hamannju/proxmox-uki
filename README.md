# Proxmox UKI Tooling

Utilities and configuration templates to build and deploy signed Unified Kernel Images (UKIs) on Proxmox VE hosts.

## Requirements
- Packages: `apt install ukify sbsigntool efibootmgr efitools uuid-runtime xxd`
- Secure Boot signing material is generated on first run via `ukify genkey` (stored under `/etc/kernel/secureboot/`).

## Repository Layout
- `etc/systemd/ukify.conf` – base ukify configuration referenced by the hook (copy to `/etc/systemd/ukify.conf`).
- `etc/kernel/postinst.d/50-uki-sync` – postinst hook that rebuilds the UKI, signs it, syncs it to every ESP, enforces the UKI as the default entry, removes legacy kernel/initrd layouts, and sets the boot menu timeout.
- `etc/initramfs-tools/scripts/local-top/zz-tpm2-unseal` – initramfs helper that unseals a TPM2-protected secret during early boot with bounded retries.
- `etc/uki/tpm-unseal.conf.example` – sample configuration for the TPM unseal helper.
- `scripts/uki-migrate.sh` – non-interactive installer/uninstaller for switching between UKI-only and stock Proxmox boot flows.
- `scripts/tpm2-seal-uki.sh` – generates sealed secret blobs plus PCR policy/signature inputs for the initramfs helper.
- `scripts/disable-proxmox-stock-boot.sh` – idempotent helper to disable the stock `zz-proxmox-boot` hook and divert `proxmox-boot-tool`.
- `scripts/` – helper utilities for mounting ESPs (`mount-esp.sh`, `umount-esp.sh`) and shared logic (`esp-helper.sh`).
- `requirements/` – captured discovery notes and requirements for the UKI workflow.

## Quick start
1. Install the required packages.
2. Run `scripts/uki-migrate.sh install` as root to migrate the host into UKI mode. The script disables legacy hooks, copies the UKI assets, rebuilds initramfs + UKIs for every installed kernel, and syncs them to all ESPs.
3. Use `scripts/uki-migrate.sh status` to confirm the state. Revert any time with `scripts/uki-migrate.sh uninstall`, which restores the stock hooks, makes legacy loader entries the default boot target, and leaves UKI artefacts available for manual fallback (add `--purge-uki` to remove them entirely).

## Manual setup (optional)
If you prefer to stage components by hand:
1. Disable stock boot hooks with `scripts/disable-proxmox-stock-boot.sh`.
2. Copy `etc/systemd/ukify.conf` to `/etc/systemd/ukify.conf` and `etc/kernel/postinst.d/50-uki-sync` to `/etc/kernel/postinst.d/50-uki-sync` (chmod `0755`).
3. Optionally copy the TPM helper (`etc/initramfs-tools/scripts/local-top/zz-tpm2-unseal`) and config template (`etc/uki/tpm-unseal.conf.example`); exporting `UKI_REPO_ROOT` lets the hook locate repo assets.
4. Run `/etc/kernel/postinst.d/50-uki-sync "$(uname -r)"` once to seed the initial UKI. Future kernel installs trigger it automatically.

## Handy Commands
- Inspect generated UKI: `ukify inspect build/uki/proxmox-<kernel>.efi --measure`
- Verify signature: `sbverify --list build/uki/proxmox-<kernel>.efi`
- View loader state: `bootctl status`
- Mount the first ESP for manual work: `scripts/mount-esp.sh /tmp/esp` (sets `$ESP_MOUNT_POINT`)
- Adjust the default entry on a mounted ESP: `bootctl --esp-path="$ESP_MOUNT_POINT" set-default proxmox-uki-<kernel>.conf`

## References
- Proxmox Secure Boot: https://pve.proxmox.com/wiki/Secure_Boot_Setup
- systemd ukify: https://www.freedesktop.org/software/systemd/man/latest/ukify.html
