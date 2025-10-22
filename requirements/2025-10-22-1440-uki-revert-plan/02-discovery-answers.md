## A1
Yes — the revert tooling remains CLI-driven; no GUI integration planned.

## A2
Yes — it must be safe to run via remote SSH sessions, including mobile clients.

## A3
Yes — Secure Boot keys and TPM blobs stay untouched unless regeneration is explicitly requested.

## A4
No — there is no reliable manual rollback today, so automation must cover the gap.

## A5
Yes — we can assume local package access/network for commands such as `proxmox-boot-tool refresh`.
