# Proxmox UKI Install/Uninstall Automation Requirements

## Problem Statement
Operators need a reliable, non-interactive script-driven way to migrate an existing Proxmox VE host into the UKI-only boot workflow and to roll back to the stock Proxmox bootloader configuration. Manual steps are fragile and require troubleshooting. The automation must manage sensitive signing material, rebuild UKIs for all kernels, and leave rollback artifacts intact.

## Functional Requirements
- Provide an `install` mode that:
  - Verifies prerequisites (root, required packages, mounted ESPs, presence of `ukify`, `sbsign`, etc.).
  - Stubs stock hooks (`zz-proxmox-boot`, `proxmox-boot-tool`) using logic from `scripts/disable-proxmox-stock-boot.sh`.
  - Deploys `etc/kernel/postinst.d/50-uki-sync`, `etc/systemd/ukify.conf`, and TPM helper assets, respecting existing Secure Boot keys (abort instead of overwriting if keys exist).
  - Regenerates initramfs and rebuilds UKIs for *all installed kernels* using the new hook, syncing them to every ESP.
  - Emits clear logs suitable for remote/SSH use and exits non-zero on failure.
- Provide an `uninstall` mode that:
  - Restores stock Proxmox hooks via `--restore` logic and re-runs `proxmox-boot-tool refresh` to republish legacy loader entries.
  - Removes (or relocates) `50-uki-sync` and TPM helper scripts, but **retains** existing UKI artifacts (`/EFI/Linux/proxmox-*.efi`, UKI loader entries) for fallback.
  - Optionally re-generates initramfs without TPM helper if necessary.
- Offer a dry-run / status mode summarizing current state (UKI vs legacy) without changes.
- Operate fully non-interactively with flags to skip optional steps; default behavior should be safe on repeat runs.

## Technical Requirements
- Script location: place installer under `scripts/uki-migrate.sh` (or similar). Use bash with `set -euo pipefail` and reusable helper functions.
- Leverage existing helper `scripts/disable-proxmox-stock-boot.sh` rather than duplicating logic; call via library sourcing or command execution.
- Detect installed kernels via `dpkg -l 'proxmox-kernel-*-pve-signed'` and iterate through versions when rebuilding UKIs.
- Use `update-initramfs -u -k <version>` and `/etc/kernel/postinst.d/50-uki-sync <version>` to ensure TPM helper inclusion and UKI regeneration.
- Maintain backups of configs where appropriate (copy old `systemd/ukify.conf`, `50-uki-sync` if overwriting) and document backup paths.
- For Secure Boot keys under `/etc/kernel/secureboot/`, abort if custom keys exist unless `--force` is passed. TPM blobs under `/etc/uki/` may be regenerated when re-running install.

## Implementation Notes
- Consider a small library under `scripts/lib/` for shared logging/status helpers if duplication appears.
- Ensure uninstall removes the initramfs TPM helper (`/etc/initramfs-tools/scripts/local-top/90-tpm2-unseal`) and optionally triggers `update-initramfs -u -k all` to drop it from future initramfs images.
- Document usage in README (install/uninstall commands, dry-run flag, required environment variables).

## Acceptance Criteria
- Running `scripts/uki-migrate.sh install` on a stock Proxmox system results in UKI booting, stock hooks stubbed, UKIs present for all kernels, and TPM helper embedded.
- Running `scripts/uki-migrate.sh uninstall` restores stock boot, un-stubs hooks, re-synchronizes ESPs via `proxmox-boot-tool`, and leaves UKI artifacts untouched.
- `scripts/uki-migrate.sh status` (or similar) accurately reports current mode, hook states, and ESP contents.
- Repeat runs are idempotent; state checks prevent destructive or redundant actions unless explicitly forced.
