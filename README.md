# nix

```bash
git clone https://github.com/DevTheCoder-py/nix ~/nixos-config
sudo nixos-generate-config --root /mnt
cp /mnt/etc/nixos/hardware-configuration.nix ~/nixos-config/nixos/
git -C ~/nixos-config add nixos/hardware-configuration.nix

sudo nixos-install --flake ~/nixos-config#nix
```

After first boot:

```bash
cd ~/nixos-config
sudo nixos-rebuild switch --flake .#nix
```
