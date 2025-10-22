## A6
Yes — regenerate initramfs and rebuild UKIs for every installed kernel to maintain consistent coverage.

## A7
Yes — restoring the stock hook and calling `proxmox-boot-tool refresh` is required during uninstall.

## A8
No — retain UKI artifacts (EFI/Linux images, loader entries) after uninstall in case of fallback needs.

## A9
Yes — Secure Boot keys should be reused if they exist (abort overwrites), while TPM blobs may be regenerated and overwrite prior versions.

## A10
Yes — scripts must support fully non-interactive execution with configurable flags for automation.
