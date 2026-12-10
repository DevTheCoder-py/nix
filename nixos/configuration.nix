{
  pkgs,
  username,
  hostname,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
  ];

  # ---------------------------------------------------------------------------
  # Boot & Storage
  # ---------------------------------------------------------------------------
  # Dual-boot note (1 SSD vs. 2 SSDs):
  # - On 1 SSD (or 2 SSDs sharing one 2 GB FAT32 /boot ESP), systemd-boot
  #   auto-detects Windows Boot Manager directly.
  # - If using separate EFI partitions across 2 SSDs, switch OS via the UEFI
  #   boot menu, or migrate to limine + sbctl (Secure Boot) post-install.
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 10;
    };
    efi.canTouchEfiVariables = true;
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;

  # ---------------------------------------------------------------------------
  # Nix & Nixpkgs
  # ---------------------------------------------------------------------------
  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  # ---------------------------------------------------------------------------
  # Networking, Locale & Timezone
  # ---------------------------------------------------------------------------
  networking = {
    hostName = hostname;
    networkmanager.enable = true;
  };

  time.timeZone = "Asia/Singapore";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";

  # ---------------------------------------------------------------------------
  # Bluetooth & Desktop Integration
  # ---------------------------------------------------------------------------
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;
  services.gvfs.enable = true;
  programs.nm-applet.enable = true;

  # ---------------------------------------------------------------------------
  # User Account & Shell
  # ---------------------------------------------------------------------------
  programs.fish.enable = true;

  users.users.${username} = {
    isNormalUser = true;
    shell = pkgs.fish;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "gamemode"
    ];
  };

  # ---------------------------------------------------------------------------
  # Graphics (AMD/Intel active by default; uncomment NVIDIA block if needed)
  # ---------------------------------------------------------------------------
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # -- NVIDIA toggle (uncomment if target PC has an NVIDIA GPU) --
  # services.xserver.videoDrivers = [ "nvidia" ];
  # hardware.nvidia = {
  #   modesetting.enable = true;
  #   open = true;
  #   powerManagement.enable = false;
  #   nvidiaSettings = true;
  # };

  # ---------------------------------------------------------------------------
  # Audio (PipeWire)
  # ---------------------------------------------------------------------------
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ---------------------------------------------------------------------------
  # Power Management & Backlight
  # ---------------------------------------------------------------------------
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  # Allow the video group to adjust backlight brightness via brightnessctl.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="backlight", RUN+="${pkgs.coreutils}/bin/chgrp video /sys/class/backlight/%k/brightness", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys/class/backlight/%k/brightness"
  '';

  # ---------------------------------------------------------------------------
  # Gaming
  # ---------------------------------------------------------------------------
  programs.steam.enable = true;
  programs.gamemode.enable = true;
  programs.gamescope.enable = true;
  services.udev.packages = [ pkgs.game-devices-udev-rules ];

  # ---------------------------------------------------------------------------
  # Compatibility & Core Dev Tooling
  # ---------------------------------------------------------------------------
  programs.nix-ld.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  environment.systemPackages = with pkgs; [
    git
    steam-run
    neovim
    wget
    curl
    xwayland-satellite # Kept in PATH so Niri launches Steam/X11 apps cleanly
    polkit_gnome
  ];

  # ---------------------------------------------------------------------------
  # Greeter & Wayland Compositors
  # ---------------------------------------------------------------------------
  # Allow swaylock to authenticate through PAM.
  security.pam.services.swaylock = { };

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --remember-session --sessions /run/current-system/sw/share/wayland-sessions";
        user = "greeter";
      };
    };
  };

  # Built-in Niri module (also configures xdg-desktop-portal-gnome/gtk, polkit, gnome-keyring)
  programs.niri.enable = true;

  # Minimal fallback session. Trim `grim` from the module's default
  # extraPackages; screenshots are handled natively by Niri.
  programs.sway = {
    enable = true;
    extraPackages = with pkgs; [
      brightnessctl
      foot
      pulseaudio
      swayidle
      swaylock
      wmenu
    ];
  };

  # Polkit authentication agent for GUI privilege prompts under Niri/Sway
  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "polkit-gnome-authentication-agent-1";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

  # Do not change after initial install
  system.stateVersion = "25.11";
}
