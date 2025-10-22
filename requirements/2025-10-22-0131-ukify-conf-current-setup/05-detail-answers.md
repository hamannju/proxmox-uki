## A7: Yes — include `/etc/os-release` so the UKI carries clear OS metadata.
## A8: Yes — lock `Stub=/usr/lib/systemd/boot/efi/linuxx64.efi.stub` for consistency with Proxmox’s systemd-stub.
## A9: Yes — set `Uname=$(uname -r)` to mirror the running kernel metadata.
## A10: Yes — enable TPM measurements with `Measure=yes` and `PCRBanks=sha256`.
## A11: Yes — continue using `proxmox-boot-tool refresh` to sync the UKI across all ESPs.
