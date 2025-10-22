## Q6: When installing UKI mode, should the script automatically regenerate initramfs and UKIs for every currently installed kernel?
**Default if unknown:** Yes — ensures consistent boot options across rollback windows.

## Q7: During uninstall, should the script restore `/etc/kernel/postinst.d/zz-proxmox-boot` and call `proxmox-boot-tool refresh` to repopulate legacy loader entries?
**Default if unknown:** Yes — mirrors the stock Proxmox behavior.

## Q8: Must the uninstall flow retain any UKI artifacts (EFI/Linux images or loader entries) for fallback, or can it delete them after confirming success?
**Default if unknown:** No — clean up UKI assets once stock boot is restored.

## Q9: Should the scripts create backups of Secure Boot keys or TPM blobs before modifying/removing related files?
**Default if unknown:** Yes — prefer safe backups before adjustments.

## Q10: Do we require non-interactive (fully automated) operation with sensible defaults, or can the scripts prompt for confirmation at key steps?
**Default if unknown:** Yes — prioritize non-interactive execution for automation pipelines.
