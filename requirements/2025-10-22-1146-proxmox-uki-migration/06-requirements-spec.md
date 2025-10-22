# Proxmox UKI-Only Boot Migration Requirements

## Problem Statement
Proxmox VE 9 hosts still run the default kernel post-install hooks (`zz-proxmox-boot`, `proxmox-boot-tool refresh`) that copy vmlinuz/initrd pairs into EFI partitions and manage loader entries. To migrate fully to Unified Kernel Images (UKIs) built by this repository, the boot pipeline must stop publishing split kernel/initrd assets, ensure ESPs contain signed UKIs only, and embed TPM unsealing helpers into the initramfs so secrets like ZFS keys can unlock automatically during early boot.

## Functional Requirements
- Disable `/etc/kernel/postinst.d/zz-proxmox-boot` so `50-uki-sync` becomes the sole post-install ESP sync mechanism.
- Remove automatic calls to `proxmox-boot-tool refresh` in the upgrade path (e.g., drop triggers or wrappers that invoke it after kernel installs).
- Ensure the UKI hook rebuilds, signs, and copies `proxmox-<kver>.efi` into `EFI/Linux/` for every ESP UUID in `/etc/kernel/proxmox-boot-uuids`, overwriting older revisions.
- During each run, prune residual `EFI/proxmox/<kver>/` directories and any legacy loader entries to avoid dual boot paths.
- Add initramfs build steps that package TPM unseal tools/scripts so every generated UKI can recover the sealed secret during boot without additional hooks.
- Preserve `proxmox-auto-removal`, `initramfs-tools`, and other maintenance hooks that manage initrd generation and kernel retention policies.
- Keep GRUB artifacts removed/absent; systemd-boot with signed UKIs becomes the only bootloader path supported.

## Technical Requirements
- Update `etc/kernel/postinst.d/50-uki-sync` to:
  - Detect and remove `EFI/proxmox/` directories plus obsolete `loader/entries/proxmox-*.conf` files before writing UKI entries.
  - Embed or call out to TPM helper scripts that land in the initramfs; store helper code under `scripts/` and integrate via a reproducible hook.
  - Continue reading `/etc/kernel/cmdline` and `/etc/kernel/proxmox-boot-uuids`, matching Proxmox conventions.
- Adjust system configuration so `zz-proxmox-boot` and `proxmox-boot-tool refresh` no longer run (e.g., rename scripts out of the hook directory or wrap them in no-op stubs) while documenting the change.
- Validate ESP updates with `bootctl --esp-path=<mp> set-default` to keep the UKI entry as the default, matching existing behavior.
- Ensure Secure Boot signing remains intact (`sbsign` settings in `etc/systemd/ukify.conf`).

## Implementation Considerations
- Provide documentation for disabling stock hooks safely (e.g., move to `/etc/kernel/postinst.d.disabled/`).
- Consider backup copies of legacy loader entries before deletion in case of rollback.
- Integrate TPM tooling via a deterministic initramfs overlay (e.g., add a hook under `/etc/initramfs-tools/scripts/` that `50-uki-sync` copies during each build).
- Confirm PCR measurements (7, 11) still cover the UKI; keep `ukify` invocation parameters stable.

## Acceptance Criteria
- Kernel upgrades rebuild a single signed UKI per version; no `EFI/proxmox/` directories or legacy loader entries remain on ESPs.
- Post-install logs show only `50-uki-sync` handling ESP sync; `proxmox-boot-tool refresh` is not invoked.
- Bootctl default entry points to `proxmox-uki-<kver>.conf`, and the signed UKI boots successfully via systemd-boot.
- TPM-sealed secret is accessible in initramfs from the UKI-generated environment (test unseal and key handoff).
- Secure Boot validation passes (`sbverify` or firmware) for every generated UKI.

## Assumptions
- Administrators manage the flow via shell tooling/scripts in this repo; no Proxmox GUI integration is required.
- Mobile/tablet browser access to Proxmox management remains unaffected because boot tooling is headless.
- Host maintains local console access for recovery; offline operation is not a requirement.
