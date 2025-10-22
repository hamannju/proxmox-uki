# ZFS TPM Autounlock Preparation Requirements

## Problem Statement
We need to automate unlocking of ZFS datasets during initramfs by unsealing a TPM-protected secret tied to PCR11 measurements emitted by `ukify`. The previous solution required manual passphrase entry and relied on PCR7+11 policies, which conflict with the current UKI tooling. Our goal is to seal (and later unseal) a passphrase via TPM with PCR11-only policies, feed it directly into `zfs load-key`, and integrate all pieces with the existing UKI automation pipeline.

## Functional Requirements
- Provide a tooling workflow to generate PCR11 predictions from `ukify` outputs and produce TPM sealing commands/policy digests for a dummy passphrase (extendable to real keys).
- Extend the existing initramfs helper (`etc/initramfs-tools/scripts/local-top/90-tpm2-unseal`) to pipe the unsealed secret directly into `zfs load-key` for designated datasets.
- Allow configuration (likely via `/etc/uki/tpm-unseal.conf` or a companion file) to switch between dummy and production passphrases without code changes.
- Integrate autounlock assets into `scripts/uki-migrate.sh install` so kernel updates automatically copy the helper and configs.
- Provide an opt-out/maintenance flag that disables autounlock while keeping the UKI tooling operational; the system should then fall back to manual passphrase entry.

## Technical Requirements
- Reuse the TPM helper to unseal the secret; introduce a mechanism (pipe or named pipe) to feed `zfs load-key` without writing plaintext to disk unless explicitly configured.
- Store sealed blobs and configuration under `/etc/uki/` with strict permissions; document how to rotate keys.
- Add helper scripts to automate sealing, referencing PCR11 digests (e.g., via `systemd-measure predict` with the UKI stub phase) and storing policy fragments needed for `tpm2_unseal`.
- Update documentation (README) to cover sealing steps, configuration knobs, and maintenance mode flag.

## Implementation Considerations
- Evaluate the legacy repo (`/root/github/zfs-encrypted-root-with-tpm2-autounlock`) to borrow key piping logic for initramfs.
- Ensure initramfs hook logs minimal info (no sensitive data) and handles failure gracefully, falling back to manual entry if unseal fails.
- Keep integration with `uki-migrate.sh` idempotent; repeated installs shouldn’t regenerate or overwrite sealed blobs unless requested.

## Acceptance Criteria
- Running the sealing tool produces a TPM-protected blob tied to PCR11 predictions for the current UKI.
- Booting the system with autounlock enabled unseals the secret during initramfs and loads the ZFS dataset without manual intervention.
- Disabling autounlock restores manual passphrase entry without breaking UKI boot.
- Documentation clearly explains setup, sealing, and maintenance workflows.
