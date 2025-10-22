## Q1: Will administrators interact with UKI management through the Proxmox web UI or shell tools exposed by this repo?
**Default if unknown:** Yes — Proxmox typically surfaces host boot management through its web UI, and our scripts already expect operator interaction.

## Q2: Does the UKI-only boot path need to remain compatible with Proxmox-managed mobile/tablet workflows (e.g., remote UI from touch devices)?
**Default if unknown:** Yes — Proxmox VE administrators often monitor clusters from mobile browsers, so we assume parity unless told otherwise.

## Q3: Will migrating to UKI-only boot involve handling sensitive secrets (e.g., TPM-sealed passphrases) during automated updates?
**Default if unknown:** Yes — the roadmap explicitly mentions sealing ZFS keys, so we should assume sensitive data is in scope.

## Q4: Do operators currently rely on the existing Proxmox boot tooling (zz-proxmox-boot, proxmox-boot-tool) as the primary workflow?
**Default if unknown:** No — we are planning to replace these hooks with repo-provided automation, implying no existing acceptable workaround.

## Q5: Must the UKI deployment and TPM-sealed secret retrieval function without network connectivity during boot/update cycles?
**Default if unknown:** No — initramfs typically runs offline, but we can assume updates may occur with connectivity unless specified.
