## Q6: During revert, should we explicitly set the default boot entry (via `bootctl set-default`) to the most recent non-UKI loader entry?
**Default if unknown:** Yes — guarantees post-revert boots use legacy kernel/initrd.

## Q7: Do we need to rename or relocate UKI loader entries (`proxmox-uki-*.conf`) so they no longer match the `proxmox-*` wildcard while remaining available as manual fallbacks?
**Default if unknown:** Yes — avoids them being auto-selected while keeping them accessible.

## Q8: Should the revert flow regenerate loader configs after renaming entries (e.g., run `bootctl update` or re-run `proxmox-boot-tool refresh`) to ensure consistent menu ordering?
**Default if unknown:** Yes — ensures systemd-boot sees the updated files.

## Q9: Do we need to adjust documentation to instruct operators that uninstall leaves UKI images in place but boots legacy kernels by default?
**Default if unknown:** Yes — clarity helps avoid confusion.

## Q10: Should uninstall offer an optional flag to *remove* UKI artifacts entirely if the operator decides they are no longer needed?
**Default if unknown:** No — removal should be opt-in and separate from the default revert path.
