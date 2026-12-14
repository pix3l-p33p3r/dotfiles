# Drop-in /etc/nixos/configuration.nix for the Pixel Terminal guest when
# rebuilding against the guest's existing <nixos-avf/avf> NIX_PATH (infect layout).
# Prefer the flake `nixosConfigurations.pixel-terminal` when deploying from
# a checked-out copy of this repo on the guest.
{ config, lib, pkgs, ... }:
{
  imports = [
    <nixos-avf/avf>
  ];

  system.stateVersion = "26.05";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nixpkgs.config.allowUnfree = true;
  environment.localBinInPath = true;
  services.getty.autologinUser = lib.mkDefault "droid";

  # Silence / migrate options the stock avf module still sets on older copies.
  # Harmless if already using the new names.
  services.resolved.settings.Resolve.DNSSEC = lib.mkDefault "no";

  systemd.services.nixos-avf-postboot = {
    description = "One-shot restore from /mnt/shared/nixos-postboot";
    wantedBy = [ "multi-user.target" ];
    after = [
      "local-fs.target"
      "network-online.target"
    ];
    wants = [ "network-online.target" ];
    unitConfig.ConditionPathExists = [
      "/mnt/shared/nixos-postboot/00-restore-and-smoke.sh"
      "!/var/lib/nixos-avf-postboot.done"
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash /mnt/shared/nixos-postboot/00-restore-and-smoke.sh";
      ExecStartPost = "${pkgs.coreutils}/bin/touch /var/lib/nixos-avf-postboot.done";
      RemainAfterExit = true;
    };
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  networking.firewall.allowedTCPPorts = lib.mkAfter [
    22
    1986
  ];

  # CLI baseline until Home Manager flake switch is available on-device.
  environment.systemPackages = with pkgs; [
    zsh
    atuin
    zoxide
    direnv
    bat
    eza
    fd
    fzf
    ripgrep
    jq
    git
    gh
    neovim
    tmux
    btop
    curl
    wget
    lazygit
    openssh
    tailscale
  ];

  programs.zsh.enable = true;
  users.users.droid.shell = pkgs.zsh;
}
