## A6
No fixed file needed — we can pipe the unsealed secret directly into `zfs load-key`, matching the previous implementation (write-to-file support optional).

## A7
Yes — automatically generating TPM sealing policy data from `ukify` PCR11 predictions avoids manual errors.

## A8
Yes — configuration should allow toggling between dummy passphrases and production ZFS keys without modifying code.

## A9
Yes — integrate the autounlock assets into `scripts/uki-migrate.sh install` so kernel updates continue to embed the helper.

## A10
Yes — provide a configuration/flag to disable autounlock (maintenance mode) while leaving UKI tooling intact.
