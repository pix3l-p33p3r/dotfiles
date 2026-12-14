{ pkgs, ... }:
# Ubuntu GNOME/X11 on c4r9p3: mutter already composites, so picom exits with
# "Another composite manager is already running". Hyprland windowrules in
# configs/desktop/hyprland/core/settings.nix do not apply on this session.
# Instead set _NET_WM_WINDOW_OPACITY (mutter honors it on X11) for the IDE
# StartupWMClass values from desktop.nix — opacity 0.80 to match kitty.conf.
let
  opacityPercent = 80;
  script = ./window-opacity.sh;
  # Absolute paths: GNOME autostart runs outside nix-user-chroot.
  autostart = pkgs.writeText "window-opacity.desktop" ''
    [Desktop Entry]
    Type=Application
    Version=1.0
    Name=Window Opacity
    Comment=Per-window opacity for Cursor / Grok Bot / Antigravity on GNOME X11
    Exec=/home/elel-yak/.local/bin/window-opacity daemon
    TryExec=/home/elel-yak/.local/bin/window-opacity
    Terminal=false
    NoDisplay=true
    X-GNOME-Autostart-enabled=true
    X-GNOME-Autostart-Phase=Application
  '';
  picomExample = pkgs.writeText "picom.conf.example" ''
    # Example only — NOT used on Ubuntu GNOME/X11 (mutter owns compositing).
    # On a bare X11 WM without a compositor:
    #   picom --config ~/.config/picom/picom.conf.example
    opacity-rule = [
      "${toString opacityPercent}:class_g = 'Cursor'",
      "${toString opacityPercent}:class_g = 'cursor'",
      "${toString opacityPercent}:class_g = 'grok-bot'",
      "${toString opacityPercent}:class_g = 'antigravity'",
      "${toString opacityPercent}:class_g = 'antigravity-ide'",
      "${toString opacityPercent}:class_i = 'Cursor'",
      "${toString opacityPercent}:class_i = 'cursor'",
      "${toString opacityPercent}:class_i = 'grok-bot'",
      "${toString opacityPercent}:class_i = 'antigravity'",
      "${toString opacityPercent}:class_i = 'antigravity-ide'"
    ];
  '';
in
{
  # Host-readable copies: GNOME autostart and the daemon run outside nix-user-chroot.
  home.hostFiles = {
    ".local/bin/window-opacity" = {
      source = script;
      executable = true;
    };
    ".config/autostart/window-opacity.desktop".source = autostart;
    ".config/picom/picom.conf.example".source = picomExample;
  };
}
