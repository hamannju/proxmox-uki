## Repository structure and tooling
- Minimal repo with helper scripts in `scripts/` for mounting/unmounting ESPs and interacting with Proxmox boot tooling. `scripts/esp-helper.sh` abstracts mounting ESPs listed in `/etc/kernel/proxmox-boot-uuids` and locating UKIs.
- `README.md` outlines required packages (`sbsigntool`, `efibootmgr`, `efitools`, `uuid-runtime`) and suggests mounting ESP via `scripts/mount-esp.sh` before running `bootctl` against `/tmp/esp`.

## System state relevant to UKI generation
- Current running kernel: `6.14.8-2-pve` (`uname -r`). Newer kernel artifacts also present under `/boot`.
- Initramfs artifacts live under `/boot/initrd.img-*`; e.g. `initrd.img-6.14.8-2-pve` aligns with the running kernel.
- Kernel command line canonical source is `/etc/kernel/cmdline` (`root=ZFS=rpool/ROOT/pve-1 boot=zfs`).
- Proxmox boot tool tracks ESPs via `/etc/kernel/proxmox-boot-uuids` (two UUIDs detected), matching helper library expectations.

## Bootloader/UKI workflow cues
- Scripts anticipate UKIs deployed under `EFI/Linux/proxmox-<kernel>.efi` per helper search logic.
- Tooling assumes systemd-boot-style layout and leverages `bootctl`, aligning with Proxmox boot process described in upstream docs.

## Anticipated touchpoints for `ukify.conf`
- Need to reference kernel image `/boot/vmlinuz-<kernel>`, initrd `/boot/initrd.img-<kernel>`, cmdline file `/etc/kernel/cmdline`.
- Future Secure Boot integration requires signing workflow but current phase can remain unsigned or use placeholder key directives.
