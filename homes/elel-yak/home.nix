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
    ./modules/window-opacity.nix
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
      if [[ ''${3:-} == busy && -d $1 && ! -L $1 ]]; then return 0; fi
      run bash ${./modules/offload-directory.sh} "$1" "$2"
    }
    cursor_state=idle
    if /usr/bin/pgrep -u "$UID" -f '(/Cursor|cursor-ide)' >/dev/null; then cursor_state=busy; fi
    offload "$HOME/.config/Cursor" "/goinfre/elel-yak/config/Cursor" "$cursor_state"
    offload "$HOME/.config/cursor/chats" "/goinfre/elel-yak/config/cursor-chats" "$cursor_state"
    offload "$HOME/.cursor/plugins" "/goinfre/elel-yak/cursor/plugins" "$cursor_state"
    offload "$HOME/.cursor/projects" "/goinfre/elel-yak/cursor/projects" "$cursor_state"
    offload "$HOME/.cursor/extensions" "/goinfre/elel-yak/cursor/extensions" "$cursor_state"
    run mkdir -p "/goinfre/elel-yak/elan"
    offload "$HOME/.elan" "/goinfre/elel-yak/elan"
    offload "$HOME/.gemini" "/goinfre/elel-yak/gemini"
    offload "$HOME/.gemini/bin" "/goinfre/elel-yak/gemini-bin"
    offload "$HOME/.oh-my-zsh" "/goinfre/elel-yak/oh-my-zsh"
    offload "$HOME/.config/Grok Bot" "/goinfre/elel-yak/config/Grok-Bot"
    offload "$HOME/.grok/downloads" "/goinfre/elel-yak/grok/downloads"
    offload "$HOME/.grok/marketplace-cache" "/goinfre/elel-yak/grok/marketplace-cache"
    # Chrome locks its profile while running.
    if ! /usr/bin/pgrep -u "$UID" -f '/google/chrome/chrome' >/dev/null 2>&1; then
      offload "$HOME/.config/google-chrome" "/goinfre/elel-yak/config/google-chrome"
    fi
  '';
}
