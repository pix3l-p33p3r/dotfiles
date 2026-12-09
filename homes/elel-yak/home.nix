{
  config,
  pkgs,
  lib,
  antigravity,
  codex-desktop-linux,
  nixGLIntel,
  ...
}:
{
  imports = [
    # Shared base modules from pix3l-p33p3r/dotfiles
    ../../configs/terminal/tmux.nix
    ../../configs/terminal/yazi.nix
    ../../configs/media/zathura.nix
    ../../configs/development/git.nix
    ../../configs/media/ani-cli.nix

    # 1337 cluster deviant modules
    ./modules/host-files.nix
    ./modules/packages.nix
    ./modules/shell.nix # kitty.conf stays a real file; do not enable programs.kitty
    ./modules/desktop.nix
    ./modules/theming.nix
    ./modules/antigravity.nix
    ./modules/codex.nix
    ./modules/nix-editors.nix
  ];

  # Cluster overrides over shared base modules
  home.packages = [ nixGLIntel ];
  programs.git.settings.commit.gpgsign = lib.mkForce false;
  programs.atuin.enable = true;

  # Catppuccin Mocha Lavender for portable CLI/TUI apps (matches homes/pixel-peeper/catppuccin.nix).
  # Keep catppuccin.kitty.enable = false — kitty.conf stays a real file outside nix-user-chroot.
  catppuccin = {
    enable = true;
    autoEnable = false;
    flavor = "mocha";
    accent = "lavender";
    bat.enable = true;
    btop.enable = true;
    eza.enable = true;
    fzf.enable = true;
    tmux.enable = true;
    atuin.enable = true;
    lazygit.enable = true;
  };

  home.username = "elel-yak";
  home.homeDirectory = "/home/elel-yak";
  home.stateVersion = "24.11";

  nixpkgs.config.allowUnfree = true;

  programs.home-manager.enable = true;

  # nix-setup points the bootstrap Nix at the same file (NIX_USER_CONF_FILES).
  xdg.configFile."nix/nix.conf".source = ./bootstrap/nix.conf;

  # Goinfre-friendly XDG (matches cluster ~/.zshenv)
  xdg.enable = true;
  xdg.cacheHome = "/goinfre/elel-yak/cache";
  xdg.dataHome = "/goinfre/elel-yak/xdg-data";
  xdg.stateHome = "/goinfre/elel-yak/xdg-state";

  home.sessionVariables = {
    GOINFRE = "/goinfre/elel-yak";
    # Lean via devenv. Toolchain lives on goinfre — `toolchain-gc lean` frees it.
    ELAN_HOME = "/goinfre/elel-yak/elan";
    EDITOR = "nvim";
    VISUAL = "nvim";
    # ocl-icd + Khronos loader: rusticl (Mesa) + intel-neo from the HM profile
    OCL_ICD_VENDORS = "${config.home.profileDirectory}/etc/OpenCL/vendors";
    OPENCL_VENDOR_PATH = "${config.home.profileDirectory}/etc/OpenCL/vendors";
    # Enable rusticl on AMD (radeonsi) + Intel (iris). AMD needs kernel DRM
    # new enough for the nixpkgs mesa (see README / RT notes on 5.15).
    RUSTICL_ENABLE = "radeonsi,iris";
  };

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/.nix-profile/bin"
  ];

  # Don't clobber existing zap-managed interactive zsh; only ensure profile PATH.
  programs.bash.enable = true;

  # Antigravity IDE (and other Electron FHS apps) replace /usr inside bwrap,
  # so host /usr/share/fonts vanish. Nix fonts under the profile stay visible.
  fonts.fontconfig.enable = true;
  # Home Manager's default cachedir is the profile path inside /nix/store.
  # nix-user-chroot leaves that store user-writable, so fc-cache drops mode-0644
  # files there and `nix store optimise` warns on every one. Keep the cache on goinfre.
  fonts.fontconfig.configFile.fonts.settings.cachedir = lib.mkForce "${config.xdg.cacheHome}/fontconfig";

  # Keep heavy IDE/agent dirs on goinfre so the 4.7G $HOME never fills up.
  home.activation.goinfreOffload = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    offload() {
      local src="$1" dst="$2"
      if [ -L "$src" ]; then
        # The home link roams, but its goinfre destination is per machine.
        if [ ! -e "$src" ] && [ "$(readlink "$src")" = "$dst" ]; then
          mkdir -p "$dst"
        fi
        return 0
      fi
      if [ "''${3:-}" = busy ]; then return 0; fi
      if [ -d "$src" ]; then
        chmod -R u+w "$src" 2>/dev/null || true
        mkdir -p "$(dirname "$dst")"
        if [ -d "$dst" ]; then
          cp -af "$src/." "$dst/" || return 1
          rm -rf "$src"
        else
          mv "$src" "$dst"
        fi
        ln -sfn "$dst" "$src"
      elif [ ! -e "$src" ] && [ -d "$dst" ]; then
        mkdir -p "$(dirname "$src")"
        ln -sfn "$dst" "$src"
      fi
    }
    cursor_state=idle
    if pgrep -f '(/Cursor|cursor-ide)' >/dev/null 2>&1; then cursor_state=busy; fi
    offload "$HOME/.config/Cursor" "/goinfre/elel-yak/config/Cursor" "$cursor_state"
    offload "$HOME/.config/cursor/chats" "/goinfre/elel-yak/config/cursor-chats" "$cursor_state"
    offload "$HOME/.cursor/plugins" "/goinfre/elel-yak/cursor/plugins" "$cursor_state"
    offload "$HOME/.cursor/projects" "/goinfre/elel-yak/cursor/projects" "$cursor_state"
    offload "$HOME/.cursor/extensions" "/goinfre/elel-yak/cursor/extensions" "$cursor_state"
    mkdir -p "/goinfre/elel-yak/elan"
    offload "$HOME/.elan" "/goinfre/elel-yak/elan"
    offload "$HOME/.gemini/bin" "/goinfre/elel-yak/gemini-bin"
  '';
}
