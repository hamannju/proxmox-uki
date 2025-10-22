## Q7: Should `ukify.conf` embed OS metadata via `OSRelease=@/etc/os-release` for attestation clarity?
**Default if unknown:** Yes — including `/etc/os-release` keeps signatures tied to an identifiable Proxmox build.

## Q8: Should we explicitly point `Stub=/usr/lib/systemd/boot/efi/linuxx64.efi.stub` to ensure ukify matches Proxmox’s systemd-stub build?
**Default if unknown:** Yes — locking the stub avoids surprises if multiple EFI stubs coexist.

## Q9: Should we set `Uname=$(uname -r)` inside the config so the generated UKI advertises the running kernel version even when building offline?
**Default if unknown:** Yes — prevents mismatches if the tool runs outside of a kernel postinst hook.

## Q10: Should we enable TPM measurement output (`Measure=yes` and `PCRBanks=sha256`) so we can baseline PCR 7/11 digests during testing?
**Default if unknown:** Yes — aligns with the TPM attestation workflow we plan to use for sealing secrets.

## Q11: After building the UKI, do we expect to hand control to `proxmox-boot-tool refresh` to sync `/EFI/Linux/proxmox-<kernel>.efi` onto all ESPs listed in `/etc/kernel/proxmox-boot-uuids`?
**Default if unknown:** Yes — keeps parity with the existing Proxmox boot synchronization process.
