## A1
Yes — installation and rollback will run entirely via shell scripts; no GUI integration required.

## A2
Yes — remote SSH usage from mobile/tablet clients must work without additional UI layers.

## A3
Yes — scripts must treat Secure Boot keys, TPM blobs, and sealed secrets as sensitive artifacts.

## A4
No — existing manual migrations are unreliable and need automation.

## A5
No — scripts can assume local repositories or cached packages are present; full offline support is not mandatory.
