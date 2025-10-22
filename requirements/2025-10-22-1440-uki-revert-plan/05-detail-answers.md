## A6
Yes — explicitly set the default entry to the latest non-UKI loader file so the next boot uses legacy kernel/initrd.

## A7
Yes — rename/demote UKI loader entries so they no longer match `proxmox-*` but remain selectable manually.

## A8
Yes — after renaming, re-run the bootloader refresh (`proxmox-boot-tool refresh` or equivalent) to ensure the menu is consistent.

## A9
Yes — docs must state that uninstall boots legacy kernels by default while keeping UKI artefacts for fallback.

## A10
Yes — provide an opt-in flag to remove UKI artefacts entirely for operators who want to reclaim space or simplify the ESP.
