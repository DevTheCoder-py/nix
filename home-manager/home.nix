{
  config,
  pkgs,
  username,
  ...
}:
let
  dotfilesDir = "/home/${username}/nixos-config/dotfiles";
  mkDotfile = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/${path}";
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
  # Out-of-Store Dotfile Symlinks (live-editable without rebuilding Nix)
  # ---------------------------------------------------------------------------
  xdg.configFile = {
    "niri".source = mkDotfile "niri";
    "waybar".source = mkDotfile "waybar";
    "fuzzel/fuzzel.ini".source = mkDotfile "fuzzel/fuzzel.ini";
    "mako/config".source = mkDotfile "mako/config";
  };
}
