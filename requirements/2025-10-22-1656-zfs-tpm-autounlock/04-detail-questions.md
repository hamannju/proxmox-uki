## Q6: Should the initramfs helper write the unsealed passphrase to a well-known path like `/run/keys/zfs.key` for `zfs load-key` consumption?
**Default if unknown:** Yes — keeps compatibility with prior scripts and simplifies integration.

## Q7: Do we want the TPM sealing tooling to generate policy files automatically using PCR11 predictions emitted by `ukify`?
**Default if unknown:** Yes — automation reduces manual sealing mistakes.

## Q8: Must the solution support both dummy passphrases for testing and real ZFS dataset keys without code changes (config driven)?
**Default if unknown:** Yes — operators will transition from dummy to production keys.

## Q9: Should we integrate the new TPM/ZFS scripts into `scripts/uki-migrate.sh install` so future kernel installs automatically rebuild/initramfs with the autounlock helper?
**Default if unknown:** Yes — ensures updates don’t break autounlock.

## Q10: Do we need an opt-out flag to disable autounlock while keeping the UKI tooling intact (e.g., maintenance mode)?
**Default if unknown:** Yes — provides a safe fallback if TPM sealing fails.
