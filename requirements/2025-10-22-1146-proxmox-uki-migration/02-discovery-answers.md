## A1
No — day-to-day operations should flow through the shell tooling supplied by this repo; the Proxmox web UI is not part of the interaction path.

## A2
Yes — administrators often manage hosts from mobile or tablet browsers, so the UKI-only approach must not break mobile access expectations.

## A3
Yes — the workflow will carry TPM-sealed secrets (e.g., encrypted ZFS keys) through automated update hooks, so we have to treat the data as sensitive.

## A4
Yes — Proxmox’s stock hooks (`zz-proxmox-boot`, `proxmox-boot-tool`) still run automatically on kernel upgrades; we must account for or disable them.

## A5
No — update and boot flows can assume network availability isn’t required, but local console access will always be present for recovery.
