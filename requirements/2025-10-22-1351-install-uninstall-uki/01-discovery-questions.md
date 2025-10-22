## Q1: Will administrators run the install/uninstall workflow entirely from shell scripts without any Proxmox GUI integration?
**Default if unknown:** Yes — existing tooling in this repo is CLI-driven and expects root shell access.

## Q2: Should the migration scripts support remote execution (e.g., over SSH) on mobile/tablet clients without additional UI adaptations?
**Default if unknown:** Yes — Proxmox admins often manage hosts remotely, so we assume remote compatibility.

## Q3: Will the automation handle sensitive artifacts (Secure Boot keys, TPM-sealed blobs) during install/uninstall?
**Default if unknown:** Yes — migration touches UKI signing keys and TPM material.

## Q4: Do operators already have manual procedures to switch between stock Proxmox boot and UKI-only modes?
**Default if unknown:** No — assume no reliable manual fallback exists yet.

## Q5: Must the scripts succeed without network connectivity (e.g., purely offline hosts)?
**Default if unknown:** No — assume connectivity may be limited, but local execution with existing packages is acceptable.
