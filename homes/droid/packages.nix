{ pkgs, lib, inputs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  agyPkgs = inputs.antigravity.packages.${system};
  grokAgent = pkgs.callPackage ../../pkgs/grok-agent.nix { };
  codexCli = pkgs.callPackage ../../configs/editors/codex-cli.nix { };
in
{
  home.packages = with pkgs; [
    # shell / nav
    zsh
    atuin
    carapace
    zoxide
    direnv
    starship

    # files
    bat
    eza
    fd
    fzf
    tree
    trashy
    dust
    duf
    procs
    jq
    yq-go

    # sysinfo
    btop
    fastfetch

    # text
    glow
    ripgrep
    tldr
    neovim
    delta

    # net
    curl
    wget
    gping

    # terminal mux
    tmux

    # vcs
    git
    git-lfs
    gh
    lazygit
    jujutsu

    # agents (aarch64-aware)
    agyPkgs.antigravity-cli
    grokAgent
    codexCli

    # misc
    openssh
    tailscale
  ];
}
