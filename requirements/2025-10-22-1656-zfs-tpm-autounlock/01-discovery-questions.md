## Q1: Will administrators interact with the TPM-sealed ZFS autounlock entirely through CLI workflows (no GUI integration)?
**Default if unknown:** Yes — all prior tooling in this repo is shell-based and operated over SSH.

## Q2: Must the autounlock scripts and hooks function when triggered remotely (e.g., via SSH from mobile clients) without additional UI accommodations?
**Default if unknown:** Yes — remote cluster administration is common for Proxmox nodes.

## Q3: Will the solution manage sensitive artifacts (TPM-sealed passphrases, temporary plaintext keys) that require strict handling in scripts/logs?
**Default if unknown:** Yes — TPM-sealed secrets are security-critical credentials.

## Q4: Do operators currently rely on a reliable manual process to unlock ZFS via TPM after booting a UKI?
**Default if unknown:** No — existing approaches are experimental and unsatisfactory.

## Q5: Can the autounlock workflow assume local execution during initramfs without network connectivity?
**Default if unknown:** Yes — initramfs execution should not depend on network access.
