## Q6: Should we disable `/etc/kernel/postinst.d/zz-proxmox-boot` so only `50-uki-sync` updates ESP contents?
**Default if unknown:** Yes — keeping both hooks risks duplicate loader entries and conflicting defaults.

## Q7: Should `proxmox-boot-tool refresh` remain part of the automated kernel upgrade flow once UKI-only booting is in place?
**Default if unknown:** No — the refresh call re-copies split kernel/initrd images that we plan to replace with a single UKI artifact.

## Q8: Do we need to preserve GRUB-based fallback boot entries on the ESP after migrating fully to systemd-boot + UKI?
**Default if unknown:** No — simplifying to one boot path reduces maintenance unless you require legacy firmware support.

## Q9: Should the UKI build hook proactively prune legacy `EFI/proxmox/<kver>/` directories when we disable the stock hook?
**Default if unknown:** Yes — cleaning old layouts avoids confusion and frees ESP space.

## Q10: Do we embed TPM unsealing helpers directly into the initramfs via `50-uki-sync` so the UKI always ships with the logic?
**Default if unknown:** Yes — bundling the helper guarantees secret retrieval is consistent with each signed UKI.
