# NixOS + Windows Dual-Boot & Pre-Hardware Config Plan

## Role & Operating Instructions for Agentic Execution

You are building and validating a complete, production-ready NixOS Flake + Home Manager repository on macOS (`aarch64-darwin`) targeting an `x86_64-linux` PC before the hardware arrives.

### Critical Directives

1. **Challenge Suboptimal Decisions:** Do not blindly accept every assumption, tool choice, or architecture decision in this document. Before or while executing each phase, critically evaluate whether a simpler, more idiomatic, or better-maintained NixOS approach exists (for example: standalone vs. NixOS-integrated Home Manager, `stylix` vs. manual theming, `limine` vs. `systemd-boot`, `nix-ld` vs. `appimage-run`/`steam-run`, `niri` nixpkgs module vs. `niri-flake`, or `mkOutOfStoreSymlink` trade-offs with purity). State trade-offs concisely and propose improvements where genuinely superior.
2. **Verify Against Upstream, Not Memory:** Always verify package names, NixOS module options, and KDL syntax against the actual `nixpkgs` inputs or official schemas rather than guessing option paths.
3. **Git Staging Rule:** Nix Flakes completely ignore untracked files. Every new or moved `.nix` file MUST be staged with `git add` before running any `nix eval` or `nix flake check` command.
4. **No VM Required:** Do not attempt to build Linux derivations natively on macOS unless a remote Linux builder is configured. Validate using `nix eval` on the system `toplevel.drvPath`.

---

## Target Architecture & Constraints

- **Target Hardware:** `x86_64-linux`, dual-boot with Windows 11. May have one SSD slot or two SSD slots — see the boot/storage notes.
- **Authoring Environment:** macOS (`aarch64-darwin`) inside `~/nixos-config`.
- **Base:** Custom minimal flake. The only inputs are `nixpkgs` (`nixos-unstable`) and `home-manager` (`inputs.nixpkgs.follows = "nixpkgs"`).
- **Target Directory Layout:**

```text
~/nixos-config/
├── .agents/PLAN.md
├── README.md
├── flake.nix
├── flake.lock
├── nixos/
│   ├── configuration.nix
│   └── hardware-configuration.nix   # Placeholder on macOS; replaced on target PC
├── home-manager/
│   └── home.nix
└── dotfiles/
    ├── niri/
    │   ├── config.kdl
    │   ├── monitor.kdl
    │   ├── input.kdl
    │   ├── layout.kdl
    │   ├── rules.kdl
    │   └── binds.kdl
    ├── waybar/
    │   ├── config.jsonc
    │   └── style.css
    ├── fuzzel/fuzzel.ini
    └── mako/config
```

---

## Core System Requirements (`nixos/configuration.nix`)

1. **Boot & Storage:**
   - Bootloader: `systemd-boot` with `configurationLimit = 10` and `boot.loader.efi.canTouchEfiVariables = true`. `limine` + `sbctl` (Secure Boot) are deferred until post-install if needed.
   - Dual-boot note (1 SSD vs. 2 SSDs): On a single SSD (or 2 SSDs sharing one 2 GB FAT32 `/boot` ESP), `systemd-boot` auto-detects Windows Boot Manager directly. If using separate EFI partitions across 2 SSDs, switch via the UEFI boot menu or migrate to `limine` post-install.
   - Locale & Timezone: `en_US.UTF-8` locale and `us` keyboard layout; timezone `Asia/Singapore` (UTC+8).
   - Latest kernel (`boot.kernelPackages = pkgs.linuxPackages_latest;`) and `nixpkgs.config.allowUnfree = true;`.
   - Automatic store optimization (`nix.settings.auto-optimise-store = true;`) and weekly garbage collection (`--delete-older-than 14d`).
   - Enable Flakes (`nix.settings.experimental-features = [ "nix-command" "flakes" ];`).

2. **Compatibility & Dev Tooling:**
   - `programs.nix-ld.enable = true;` for unpatched dynamically linked binaries (`uv`, Python venvs, prebuilt CLI tools).
   - `programs.direnv` with `nix-direnv.enable = true;`.
   - System packages: `git`, `steam-run`, `neovim`, `wget`, `curl`, `xwayland-satellite`, `polkit_gnome`.

3. **Gaming, Graphics & Audio:**
   - `programs.steam.enable = true;` and `programs.gamemode.enable = true;`.
   - `services.udev.packages = [ pkgs.game-devices-udev-rules ];`.
   - PipeWire stack: `services.pipewire = { enable = true; alsa.enable = true; alsa.support32Bit = true; pulse.enable = true; };` plus `security.rtkit.enable = true;`.
   - `hardware.graphics = { enable = true; enable32Bit = true; };`.
   - Clean commented NVIDIA toggle (`services.xserver.videoDrivers = [ "nvidia" ];`, `hardware.nvidia.open = true;`, `hardware.nvidia.modesetting.enable = true;`) for machines that need it.

4. **Compositor & Session:**
   - Display manager / greeter: `services.greetd` with `tuigreet` pointed at `/run/current-system/sw/share/wayland-sessions`, using `--time --remember --remember-session` and **no `--cmd`**, so niri is the default/remembered session while `sway` remains selectable at login.
   - Primary compositor: built-in `programs.niri.enable = true;` from `nixos-unstable` (no `niri-flake`). `xwayland-satellite` stays in `environment.systemPackages` so Steam and X11 apps work.
   - Minimal fallback session: `programs.sway.enable = true;` with `extraPackages` trimmed to remove `grim` (screenshots are handled natively by Niri).
   - The upstream Niri module configures XDG portals (GNOME + GTK), the polkit daemon, and gnome-keyring. A `polkit_gnome` authentication agent is added as a systemd user service for GUI privilege prompts.
   - `security.pam.services.swaylock = { };` so the lock screen can authenticate.

5. **Power & Laptop:**
   - `services.upower.enable = true;` and `services.power-profiles-daemon.enable = true;`.
   - Idle/lock via Home Manager `services.swayidle` + `programs.swaylock` (Tokyo Night themed): lock at 5 minutes, power off monitors at 10 minutes, lock before sleep and on logind lock.
   - Backlight udev rule granting the `video` group write access to `/sys/class/backlight/*/brightness` for `brightnessctl`.

---

## Visuals, Dotfiles & Home Manager (`home-manager/home.nix`)

1. **User, Integration & State:**
   - Use **NixOS-integrated Home Manager** (`home-manager.nixosModules.home-manager`) rather than standalone `homeConfigurations`, so a single `nixos-install` / `nixos-rebuild switch` manages both system and user state.
   - Parameterize `username` (`"reflexes"`, with `wheel` / sudo permissions) and `hostname` (`"nix"`) in `flake.nix` (`specialArgs`) so they aren't hardcoded across multiple files.

2. **Packages & Fonts:**
   - `home.packages`: `waybar`, `fuzzel`, `mako`, `swaybg`, `nwg-displays`, `wl-clipboard`, `brightnessctl`, `playerctl`, `niri-scratchpad`, `nerd-fonts.jetbrains-mono`, `noto-fonts`, `noto-fonts-color-emoji`.
   - Home Manager services/modules: `services.cliphist` (`allowImages = true`), `services.wl-clip-persist` (`clipboardType = "regular"`), `services.swayidle`, and `programs.swaylock`.
   - Screenshots use native Niri `screenshot` / `screenshot-screen` / `screenshot-window` with `screenshot-path null` (clipboard-only); **no `grim` or `slurp`**.
   - Terminal & shell: `kitty` and `fish`.

3. **Out-of-Store Dotfile Symlinks:**
   - Link the whole `dotfiles/niri` directory (the six modular `.kdl` files), plus `dotfiles/waybar`, `dotfiles/fuzzel/fuzzel.ini`, and `dotfiles/mako/config`, into `~/.config/...` using `config.lib.file.mkOutOfStoreSymlink` pointing to `/home/${username}/nixos-config/dotfiles/...` so visuals can be tweaked live without rebuilding Nix.
   - Avoid duplicate daemon launches: `waybar` and `mako` start once via `spawn-at-startup` in `dotfiles/niri/config.kdl`; clipboard and idle services run through systemd user units.
   - Clipboard history/persistence is managed by Home Manager `services.cliphist` and `services.wl-clip-persist`, not `spawn-at-startup`.

4. **GTK / Qt / Cursor Visual Consistency:**
   - Manual theming (no `stylix`): dark GTK theme, `dconf` color scheme `prefer-dark`, Papirus-Dark icons, Qt Adwaita platform theme, and a Bibata cursor via `home.pointerCursor`.

5. **Scratchpad & Workspace Indexing:**
   - Niri has no native scratchpad (upstream issue #845). The implemented approach is a named `scratch` workspace plus a small `niri msg` toggle script.
   - Declare static named workspaces `"1"`..`"5"` and `"scratch"` **last**. This keeps `Mod+1` as the primary workspace at boot and makes index binds predictable; `scratch` is index 6.
   - `niri-scratchpad` is a Home Manager `writeShellScriptBin` wrapper that queries `niri msg --json workspaces` and either focuses `"scratch"` or runs `focus-workspace-previous` when already there.
   - `Mod+Grave` runs `niri-scratchpad`; `Mod+Shift+Grave` moves the focused column to `"scratch"`.
   - `Mod+Shift+Return` launches `kitty --class scratchpad`; the window rule opens it floating on `"scratch"`.

6. **Clipboard Picker:**
   - `Mod+V` uses `spawn-sh` with a guarded pipeline so cancelling fuzzel does not wipe the clipboard:

```kdl
Mod+V { spawn-sh r#"sel=$(cliphist list | fuzzel --dmenu --with-nth 2) && [ -n "$sel" ] && printf '%s\n' "$sel" | cliphist decode | wl-copy"#; }
```

---

## Step-by-Step Execution Checklist

- [x] **Phase 1 — Audit & Bootstrap:** Custom flake created with `nixpkgs` (`nixos-unstable`) and `home-manager` only. Repository layout established.
- [x] **Phase 2 — Placeholder Hardware & System Modules:** Placeholder `nixos/hardware-configuration.nix` in place. `nixos/configuration.nix` covers boot, networking, PipeWire, Steam, `nix-ld`, Niri, portals, power management, backlight udev, and swaylock PAM.
- [x] **Phase 3 — Home Manager & Visual Dotfiles:** Integrated Home Manager configured with parameterized user/host, GTK/Qt/cursor theming, packages, modular Niri dotfiles, scratchpad toggle, clipboard services, and idle/lock.
- [x] **Phase 4 — Verification Gate:** `.nix` files staged with `git add`; `nix eval .#nixosConfigurations.nix.config.system.build.toplevel.drvPath` exits `0`.
- [x] **Phase 5 — Day-One Hardware Handoff Notes:** `README.md` documents the install sequence and password reminder.
- [ ] **Phase 6 — Day-One Hardware Execution (pending hardware):**
  - Generate the real hardware config: `sudo nixos-generate-config --root /mnt`.
  - Copy it over `nixos/hardware-configuration.nix` and `git add` it.
  - Populate `dotfiles/niri/monitor.kdl` manually or via `nwg-displays`.
  - Uncomment the NVIDIA block if the machine ships with NVIDIA.
  - Set the password for `reflexes`: `nixos-enter --root /mnt -c 'passwd reflexes'`.
  - Install: `sudo nixos-install --flake /mnt/home/reflexes/nixos-config#nix`.
  - Optional post-install: migrate to `limine` + `sbctl` if Secure Boot or separate-ESP unified boot is wanted.

---

## Current Status

**Completed pre-hardware:** flake, NixOS configuration, Home Manager configuration, modular Niri dotfiles, scratchpad toggle, clipboard guard, tuigreet session selection, idle/lock/power management, and clean evaluation.

**Pending hardware:** real `hardware-configuration.nix`, actual `monitor.kdl`, password setup, installation, and optional NVIDIA/Secure Boot decisions.
