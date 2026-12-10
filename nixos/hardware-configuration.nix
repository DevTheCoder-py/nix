# Placeholder hardware-configuration.nix for macOS (aarch64-darwin) flake evaluation.
# On Day One when the target PC arrives, overwrite this file with:
#   sudo nixos-generate-config --no-filesystems --root /mnt  (or copy /mnt/etc/nixos/hardware-configuration.nix)
{
  lib,
  modulesPath,
  ...
}:
{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/ESP";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
