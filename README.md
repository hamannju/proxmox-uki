# Proxmox UKI Tooling

Utilities and configuration templates to build and deploy signed Unified Kernel Images (UKIs) on Proxmox VE hosts.

## Requirements
- Packages: `apt install ukify sbsigntool efibootmgr efitools uuid-runtime xxd`
- Secure Boot signing material is generated on first run via `ukify genkey` (stored under `/etc/kernel/secureboot/`).

## Repository Layout
- `etc/systemd/ukify.conf` – base ukify configuration referenced by the hook (copy to `/etc/systemd/ukify.conf`).
- `etc/kernel/postinst.d/50-uki-sync` – postinst hook that rebuilds the UKI, signs it, syncs it to every ESP, enforces the UKI as the default entry, and sets the boot menu timeout.
- `scripts/` – helper utilities for mounting ESPs (`mount-esp.sh`, `umount-esp.sh`) and shared logic (`esp-helper.sh`).
- `requirements/` – captured discovery notes and requirements for the UKI workflow.

## Setup
1. Install the packages above on the Proxmox host.
2. Copy `etc/systemd/ukify.conf` to `/etc/systemd/ukify.conf`.
3. Copy `etc/kernel/postinst.d/50-uki-sync` to `/etc/kernel/postinst.d/50-uki-sync` and `chmod 0755` it.
4. Export `UKI_REPO_ROOT=/root/github/proxmox-uki` (or the path where this repo lives). Optional overrides:
   - `UKI_CONFIG_PATH` – alternate config path if not using `/etc/systemd/ukify.conf`.
   - `UKI_BUILD_DIR` – staging directory for signed UKIs (defaults to `<repo>/build/uki`).
   - `LOADER_TIMEOUT` – boot menu timeout in seconds (default `10`).
5. Run `/etc/kernel/postinst.d/50-uki-sync $(uname -r)` once to seed the UKI; future kernel installs trigger it automatically.

## Handy Commands
- Inspect generated UKI: `ukify inspect build/uki/proxmox-<kernel>.efi --measure`
- Verify signature: `sbverify --list build/uki/proxmox-<kernel>.efi`
- Mount first ESP for manual inspection: `scripts/mount-esp.sh /tmp/esp`
- Adjust default entry manually (if needed): `bootctl --esp-path=/tmp/esp set-default proxmox-uki-<kernel>.conf`

## References
- Proxmox Secure Boot: https://pve.proxmox.com/wiki/Secure_Boot_Setup
- systemd ukify: https://www.freedesktop.org/software/systemd/man/latest/ukify.html
