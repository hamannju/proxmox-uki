## A6
Yes — disable `/etc/kernel/postinst.d/zz-proxmox-boot` so `50-uki-sync` becomes the sole ESP updater; the stock hook would keep repopulating split kernel/initrd entries.

## A7
No — remove `proxmox-boot-tool refresh` from postinst automation; letting it run would republish legacy kernel/initrd layout alongside the UKI.

## A8
No — we can drop GRUB fallback entries, relying solely on systemd-boot with signed UKIs.

## A9
Yes — have the UKI hook clean out old `EFI/proxmox/<kver>/` directories so ESPs only contain UKI assets, preventing stale boot entries.

## A10
Yes — embed TPM unseal tooling into the initramfs so each signed UKI carries the code to recover the sealed secret during early boot.
