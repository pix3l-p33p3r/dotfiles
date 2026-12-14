{ pkgs, lib, ... }:
let
  catppuccinGtk = pkgs.catppuccin-gtk.override {
    accents = [ "lavender" ];
    variant = "mocha";
  };
  catppuccinCursors = pkgs.catppuccin-cursors.mochaLavender;
  # Match homes/pixel-peeper theming.nix: patch cat-mocha-blue -> cat-mocha-lavender.
  catppuccinPapirus = pkgs.catppuccin-papirus-folders.overrideAttrs (old: {
    installPhase = builtins.replaceStrings [ "cat-mocha-blue" ] [ "cat-mocha-lavender" ] old.installPhase;
  });
  theme = "catppuccin-mocha-lavender-standard";
  cursorTheme = "catppuccin-mocha-lavender-cursors";
  font = "JetBrainsMono Nerd Font 11";
  desktopAssets = pkgs.runCommandLocal "cluster-desktop-assets" { } ''
    mkdir -p "$out/icons" "$out/fonts"
    ln -sr "${catppuccinGtk}/share/themes" "$out/themes"
    for name in Papirus Papirus-Dark; do
      ln -sr "${catppuccinPapirus}/share/icons/$name" "$out/icons/$name"
    done
    ln -sr "${catppuccinCursors}/share/icons/${cursorTheme}" "$out/icons/${cursorTheme}"
    ln -sr "${pkgs.nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono" "$out/fonts/JetBrainsMono"
    ln -sr "${pkgs.nerd-fonts.fira-code}/share/fonts/truetype/NerdFonts/FiraCode" "$out/fonts/FiraCode"
  '';
in
{
  home.packages = [
    catppuccinGtk
    catppuccinCursors
    catppuccinPapirus
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.nerd-fonts.fira-code
  ];

  # Relative links within the store resolve under both /nix and its host mount.
  home.activation.catppuccinGnomeTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    link_asset() {
      [[ -L "$2" && "$2" -ef "$1" ]] || run ln -sfnT "$1" "$2"
    }

    assets="/goinfre/elel-yak/desktop-theme"
    link_asset "/goinfre/elel-yak${desktopAssets}" "$assets"
    run mkdir -p "$HOME/.local/share/icons" "$HOME/.local/share/fonts" "$HOME/.config/gtk-4.0"
    if [[ -d "$HOME/.themes" && ! -L "$HOME/.themes" ]]; then
      for dir in "$assets/themes/"*; do
        link_asset "$dir" "$HOME/.themes/$(basename "$dir")"
      done
    else
      link_asset "$assets/themes" "$HOME/.themes"
    fi
    for name in assets gtk.css gtk-dark.css; do
      link_asset "$assets/themes/${theme}/gtk-4.0/$name" "$HOME/.config/gtk-4.0/$name"
    done
    for name in Papirus Papirus-Dark ${cursorTheme}; do
      link_asset "$assets/icons/$name" "$HOME/.local/share/icons/$name"
    done
    link_asset "$assets/fonts" "$HOME/.local/share/fonts/catppuccin-nerd"
    run /usr/bin/fc-cache "$HOME/.local/share/fonts"
  '';

  # Host GTK apps and fontconfig read these outside the chroot.
  home.hostFiles.".config/gtk-3.0/settings.ini".source = pkgs.writeText "settings.ini" ''
    [Settings]
    gtk-application-prefer-dark-theme=1
    gtk-theme-name=${theme}
    gtk-icon-theme-name=Papirus-Dark
    gtk-cursor-theme-name=${cursorTheme}
    gtk-cursor-theme-size=24
    gtk-font-name=${font}
  '';
  home.hostFiles.".config/fontconfig/conf.d/99-catppuccin-fonts.conf".source =
    pkgs.writeText "99-catppuccin-fonts.conf" ''
      <?xml version="1.0"?>
      <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
      <fontconfig>
        <alias>
          <family>monospace</family>
          <prefer>
            <family>JetBrainsMono Nerd Font</family>
            <family>FiraCode Nerd Font</family>
            <family>Noto Color Emoji</family>
          </prefer>
        </alias>
      </fontconfig>
    '';

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      gtk-theme = theme;
      icon-theme = "Papirus-Dark";
      cursor-theme = cursorTheme;
      cursor-size = 24;
      font-name = font;
      document-font-name = font;
      monospace-font-name = font;
    };
    "org/gnome/desktop/wm/preferences".titlebar-font = "JetBrainsMono Nerd Font Bold 11";
    "org/gnome/shell/extensions/user-theme".name = theme;
  };
}
