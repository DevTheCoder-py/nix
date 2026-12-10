# NixOS Config (`nix` / `reflexes`)

Flake-based `x86_64-linux` NixOS + integrated Home Manager configuration using `nixos-unstable`, `systemd-boot`, `greetd` + `tuigreet`, `niri` (with `sway` fallback), `kitty`, `fish`, and live-editable dotfiles.

## Day-One Hardware Handoff

After partitioning/mounting your target disks at `/mnt` (and `/mnt/boot` for the ESP) from the NixOS installer ISO, clone or copy this repo to `/mnt/home/reflexes/nixos-config` (so `mkOutOfStoreSymlink` paths resolve after first boot) and run:

1. Generate the real hardware configuration for the PC:
   ```bash
   sudo nixos-generate-config --root /mnt
   ```
2. Replace the macOS placeholder with the generated hardware config and stage it for Flakes:
   ```bash
   cp /mnt/etc/nixos/hardware-configuration.nix /mnt/home/reflexes/nixos-config/nixos/hardware-configuration.nix
   git -C /mnt/home/reflexes/nixos-config add nixos/hardware-configuration.nix
   ```
3. Install NixOS from the flake:
   ```bash
   sudo nixos-install --flake /mnt/home/reflexes/nixos-config#nix
   ```

> **Post-install reminder:** Set the password for `reflexes` on first boot (or via `nixos-enter --root /mnt -c 'passwd reflexes'` before rebooting) so you can log in through `tuigreet` and use `sudo`.

## Dual-Boot Notes (1 SSD vs. 2 SSDs)

- **1 SSD (or 2 SSDs sharing one 2 GB FAT32 `/boot` ESP):** `systemd-boot` auto-detects Windows Boot Manager directly.
- **2 SSDs with separate EFI partitions:** Select your OS via the UEFI boot menu, or migrate to `limine` + `sbctl` (Secure Boot) post-install.
