{
  config,
  lib,
  pkgs,
  username,
  ...
}:
let
  dotfilesDir = "/home/${username}/nixos-config/dotfiles";
  mkDotfile = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/${path}";

  # Niri has no native scratchpad. Toggle focus to/from the named "scratch"
  # workspace, returning to the previous workspace when already there.
  niri-scratchpad = pkgs.writeShellScriptBin "niri-scratchpad" ''
    export PATH="${lib.makeBinPath [ pkgs.jq pkgs.niri ]}:$PATH"

    focused=$(niri msg --json workspaces | jq -r '.[] | select(.is_focused) | .name // ""')
    if [ "$focused" = "scratch" ]; then
      exec niri msg action focus-workspace-previous
    else
      exec niri msg action focus-workspace "scratch"
    fi
  '';
in
{
  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "25.11";

  programs.home-manager.enable = true;

  # ---------------------------------------------------------------------------
  # Shell & Terminal
  # ---------------------------------------------------------------------------
  programs.fish.enable = true;

  # `z`/`zi` only; `cd` stays the builtin.
  programs.zoxide.enable = true;

  programs.kitty = {
    enable = true;
    font = {
      name = "JetBrainsMono Nerd Font";
      size = 11;
    };
    settings = {
      background = "#1a1b26";
      foreground = "#c0caf5";
      cursor = "#c0caf5";
      selection_background = "#283457";
      selection_foreground = "#c0caf5";
      background_opacity = "0.95";
      window_padding_width = 8;
      confirm_os_window_close = 0;
    };
  };

  # ---------------------------------------------------------------------------
  # Packages & Fonts
  # ---------------------------------------------------------------------------
  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    # Wayland ecosystem (waybar & mako launched once via niri/config.kdl)
    waybar
    fuzzel
    mako
    swaybg
    nwg-displays
    wl-clipboard
    brightnessctl
    playerctl
    niri-scratchpad

    # Terminal & shell utilities
    neovim
    ripgrep
    fd
    btop

    # Browser
    firefox

    # File manager
    nautilus
    yazi

    # Media & documents
    mpv
    imv

    # System & desktop utilities
    pavucontrol
    satty

    # Development
    lazygit
    fzf
    bat
    eza

    # Archives
    zip
    unzip
    p7zip

    # Gaming
    mangohud
    protonup-qt
    prismlauncher
    wineWow64Packages.stable
    winetricks

    # Communication
    vesktop

    # Fonts
    nerd-fonts.jetbrains-mono
    noto-fonts
    noto-fonts-color-emoji
  ];

  # ---------------------------------------------------------------------------
  # Clipboard History & Persistence
  # ---------------------------------------------------------------------------
  services.cliphist = {
    enable = true;
    allowImages = true;
  };

  services.wl-clip-persist = {
    enable = true;
    clipboardType = "regular";
  };

  # ---------------------------------------------------------------------------
  # Idle, Lock & Power
  # ---------------------------------------------------------------------------
  services.swayidle = {
    enable = true;
    events = {
      before-sleep = "${pkgs.swaylock}/bin/swaylock -f";
      lock = "${pkgs.swaylock}/bin/swaylock -f";
    };
    timeouts = [
      {
        timeout = 300;
        command = "${pkgs.swaylock}/bin/swaylock -f";
      }
      {
        timeout = 600;
        command = "${pkgs.niri}/bin/niri msg action power-off-monitors";
        resumeCommand = "${pkgs.niri}/bin/niri msg action power-on-monitors";
      }
    ];
  };

  programs.swaylock = {
    enable = true;
    settings = {
      # Tokyo Night lock screen
      color = "1a1b26";
      inside-color = "1a1b26cc";
      inside-ver-color = "1a1b26cc";
      inside-wrong-color = "1a1b26cc";
      inside-clear-color = "1a1b26cc";
      inside-caps-lock-color = "1a1b26cc";
      ring-color = "414868";
      ring-ver-color = "7aa2f7";
      ring-wrong-color = "f7768e";
      ring-clear-color = "414868";
      ring-caps-lock-color = "e0af68";
      line-color = "414868";
      line-ver-color = "7aa2f7";
      line-wrong-color = "f7768e";
      line-clear-color = "414868";
      line-caps-lock-color = "e0af68";
      text-color = "c0caf5";
      text-ver-color = "7aa2f7";
      text-wrong-color = "f7768e";
      text-clear-color = "c0caf5";
      text-caps-lock-color = "e0af68";
      separator-color = "414868";
      key-hl-color = "7aa2f7";
      bs-hl-color = "f7768e";
      caps-lock-key-hl-color = "e0af68";
      caps-lock-bs-hl-color = "f7768e";
      font = "JetBrainsMono Nerd Font";
      font-size = 24;
      indicator-radius = 100;
      indicator-thickness = 7;
      show-failed-attempts = true;
    };
  };

  # ---------------------------------------------------------------------------
  # Manual GTK / Qt / Cursor Visual Consistency
  # ---------------------------------------------------------------------------
  gtk = {
    enable = true;
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    gtk4.theme = config.gtk.theme;
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };

  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
  };

  qt = {
    enable = true;
    platformTheme.name = "adwaita";
    style.name = "adwaita-dark";
  };

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  # ---------------------------------------------------------------------------
  # Default Applications
  # ---------------------------------------------------------------------------
  xdg.mimeApps = {
    enable = true;
    defaultApplications."inode/directory" = "org.gnome.Nautilus.desktop";
  };

  # ---------------------------------------------------------------------------
  # Out-of-Store Dotfile Symlinks (live-editable without rebuilding Nix)
  # ---------------------------------------------------------------------------
  xdg.configFile = {
    "niri".source = mkDotfile "niri";
    "waybar".source = mkDotfile "waybar";
    "fuzzel/fuzzel.ini".source = mkDotfile "fuzzel/fuzzel.ini";
    "mako/config".source = mkDotfile "mako/config";
  };
}
