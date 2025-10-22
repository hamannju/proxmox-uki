## A1
Yes — all TPM/ZFS automation will be CLI-driven with no GUI integration planned.

## A2
Yes — remote SSH (even from mobile devices) must work without extra UI layers.

## A3
Yes — TPM-sealed passphrases and plaintext keys require secure handling at every stage.

## A4
No — current fallback is manual passphrase entry at the console; automation must replace this when desired.

## A5
Yes — initramfs logic must succeed offline; network connectivity is not required.
