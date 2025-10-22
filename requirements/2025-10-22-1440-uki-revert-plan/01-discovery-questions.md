## Q1: Should the revert workflow remain entirely CLI-driven without adding Proxmox GUI integration?
**Default if unknown:** Yes — existing tooling is shell-based and operators expect SSH automation.

## Q2: Must the revert process work when invoked remotely (e.g., via SSH from mobile clients) without extra UI adaptations?
**Default if unknown:** Yes — remote management is common for Proxmox nodes.

## Q3: Does reverting need to preserve sensitive materials (Secure Boot keys, TPM blobs) without modification unless explicitly requested?
**Default if unknown:** Yes — we must avoid destroying signed key material by default.

## Q4: Do operators currently have any dependable manual method to flip back to stock boot once UKI mode is active?
**Default if unknown:** No — current manual steps are brittle, motivating this automation.

## Q5: Can the revert scripts assume local package repositories / connectivity for commands like `proxmox-boot-tool refresh`?
**Default if unknown:** Yes — we assume standard network access or cached packages are available.
