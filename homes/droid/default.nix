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
  ];

  home.username = "droid";
  home.homeDirectory = "/home/droid";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;
  programs.zsh.enable = true;
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
  programs.zoxide.enable = true;
  programs.atuin.enable = true;
  programs.bat.enable = true;
  programs.eza.enable = true;
  # Package only — programs.fzf + atuin both bind Ctrl-R.
  programs.fzf.enable = false;
  programs.gh.enable = true;
  programs.git.enable = true;

  # Phone has no sops — skip secret import; generate a key if missing.
  home.activation.ensureSshKey = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    SSH_KEY="${config.home.homeDirectory}/.ssh/id_ed25519"
    if [ ! -f "$SSH_KEY" ]; then
      $DRY_RUN_CMD ${pkgs.openssh}/bin/ssh-keygen -t ed25519 -N "" -f "$SSH_KEY" -C "droid@pixel-terminal"
    fi
  '';

  home.sessionVariables = {
    EDITOR = "nvim";
    GROK_DISABLE_AUTOUPDATER = "1";
  };

  home.shellAliases = {
    l = "eza --icons=always";
    ls = "eza --icons=always";
    la = "eza --icons=always -lah";
    ll = "eza --icons=always -lh";
    cat = "bat --plain";
    gcl = "git clone";
    lg = "lazygit";
    vi = "nvim";
  };
}
