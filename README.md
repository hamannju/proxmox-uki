## Commands
- scripts/mount_esp.sh && bootctl --esp-path=/tmp/esp

### ukify
- ukify inspect build/uki/proxmox-6.14.8-2-pve.efi --all --json=pretty
- ukify inspect build/uki/proxmox-6.14.8-2-pve.efi --measure

## Necessary Packages
```apt install sbsigntool efibootmgr efitools uuid-runtime```
- xxd

## References
- https://pve.proxmox.com/wiki/Secure_Boot_Setup
- 

## Kernel Postinst Hook
- Copy `etc/kernel/postinst.d/50-uki-sync` to the host at `/etc/kernel/postinst.d/50-uki-sync`, make it executable, and ensure `UKI_REPO_ROOT` points at this repository before running `proxmox-boot-tool refresh`.
- Install the static ukify defaults to `/etc/systemd/ukify.conf`; the hook will fall back to `${UKI_REPO_ROOT}/ukify.conf` if that file is missing.
- Override `LOADER_TIMEOUT` (default `10`) before running the hook if you want a different menu timeout.
