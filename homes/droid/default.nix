{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
{
  imports = [
    ./packages.nix
    ./ssh.nix
    ../../configs/development/git.nix
    ../../configs/terminal/tmux.nix
  ];

  home.username = "droid";
  home.homeDirectory = "/home/droid";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;
  # Full shell is configs/terminal/zsh (ZDOTDIR), not HM's generated zshrc.
  programs.zsh.enable = false;
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableZshIntegration = false;
  };
  programs.zoxide = {
    enable = true;
    enableZshIntegration = false;
  };
  programs.atuin = {
    enable = true;
    enableZshIntegration = false;
  };
  programs.bat.enable = true;
  programs.eza.enable = true;
  # Package only — programs.fzf + atuin both bind Ctrl-R.
  programs.fzf.enable = false;
  programs.gh.enable = true;
  programs.git.enable = true;

  # Phone has no sops — skip secret import; generate a key if missing.
  home.activation.ensureSshKey = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    PQ_KEY="${config.home.homeDirectory}/.ssh/id_mldsa44_ed25519"
    GH_KEY="${config.home.homeDirectory}/.ssh/id_ed25519"
    if [ ! -f "$PQ_KEY" ]; then
      $DRY_RUN_CMD ${pkgs.openssh}/bin/ssh-keygen -t mldsa44-ed25519 -N "" -f "$PQ_KEY" -C "droid@pixel-terminal"
    fi
    if [ ! -f "$GH_KEY" ]; then
      $DRY_RUN_CMD ${pkgs.openssh}/bin/ssh-keygen -t ed25519 -N "" -f "$GH_KEY" -C "droid@pixel-terminal-github"
    fi
  '';

  home.sessionVariables.GROK_DISABLE_AUTOUPDATER = "1";

  # Same zsh tree as the desktop. plugins.zsh overrides the recursive copy.
  home.file.".config/zsh" = {
    source = ../../configs/terminal/zsh/config;
    recursive = true;
  };
  home.file.".config/zsh/plugins.zsh".source =
    (pkgs.callPackage ../../configs/terminal/zsh/plugins.nix { }).init;
  home.file.".zshenv".text = ''
    export ZDOTDIR="$HOME/.config/zsh"
    export GH_CONFIG_DIR="$HOME/.local/share/gh"
    export PATH="$HOME/.local/bin:$HOME/.nix-profile/bin:/run/current-system/sw/bin:$PATH"
    if [[ -f "$ZDOTDIR/.zshenv" ]]; then
      . "$ZDOTDIR/.zshenv"
    fi
  '';
}
