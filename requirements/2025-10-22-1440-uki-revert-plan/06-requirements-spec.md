# Proxmox UKI Revert Improvements

## Problem Statement
Uninstalling the UKI workflow currently reinstalls stock hooks and repopulates `/EFI/proxmox`, yet systemd-boot continues defaulting to `proxmox-uki-*.conf`. Operators reboot into the UKI image instead of the legacy kernel/initrd pair, creating confusion and preventing a clean rollback. We must refine the revert automation so the host reliably boots with classic Proxmox entries while leaving UKI artefacts available for manual fallback.

## Functional Requirements
- After uninstalling, the automation must:
  - Rename or otherwise demote UKI loader entries so they no longer match the `proxmox-*` wildcard used by `loader.conf`.
  - Explicitly set the boot default (`bootctl set-default`) to the latest non-UKI entry.
  - Re-run `proxmox-boot-tool refresh` (or equivalent) to ensure loader configs reflect the new naming and content.
  - Keep UKI EFI binaries (`/EFI/Linux/proxmox-*.efi`) and loader entries accessible for manual selection.
- Provide an optional flag (e.g., `--purge-uki`) to remove UKI artefacts entirely when requested.
- Update documentation to describe the revert behaviour and fallback strategy.

## Technical Requirements
- Modify `scripts/uki-migrate.sh uninstall` to:
  - Iterate through `loader/entries/proxmox-uki-*.conf` files, renaming them to a non-conflicting prefix (e.g., `uki-proxmox-*.conf`) and updating sort-key/title accordingly.
  - Determine the most recent non-UKI loader entry (from `proxmox-<kver>.conf`) and call `bootctl --esp-path=<mp> set-default` for each ESP.
  - Invoke `proxmox-boot-tool refresh` after renaming to ensure consistency.
  - Respect the new `--purge-uki` flag, deleting UKI EFI files and renamed loader entries when supplied.
- Ensure ESP modifications run for every UUID in `/etc/kernel/proxmox-boot-uuids`, using temporary mounts similar to existing logic.
- Keep Secure Boot keys, TPM configs, and other sensitive assets untouched by default.

## Implementation Notes
- Consider extracting shared ESP traversal into helper functions to avoid duplication between install/uninstall paths.
- Ensure logging clearly states whether the machine will boot legacy or UKI on next reboot.
- The purge option should warn before removing files and may require a confirmation flag in future iterations.

## Acceptance Criteria
- Running `scripts/uki-migrate.sh uninstall` swaps the system back to legacy boot: `bootctl status` shows default entry pointing to `proxmox-<kver>.conf`, and reboot selects the legacy kernel/initrd path.
- UKI entries remain available in the boot menu under a distinct prefix (unless `--purge-uki` is provided).
- `scripts/uki-migrate.sh uninstall --purge-uki` removes UKI loader entries and EFI binaries while leaving legacy content intact.
- README or docs note the revert behaviour and optional purge flow.
