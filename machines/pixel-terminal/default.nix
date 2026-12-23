{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
{
  imports = [
    # Vendored + patched nixos-avf (mesa / resolved.dnssec warnings fixed).
    ./avf
    ./services.nix
    inputs.home-manager.nixosModules.home-manager
  ];

  system.stateVersion = "26.05";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nixpkgs.config.allowUnfree = true;

  environment.localBinInPath = true;
  services.getty.autologinUser = lib.mkDefault "droid";

  # One-shot restore from shared storage (fixed Wants= for network-online).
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

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs; };
    users.droid = import ../../homes/droid;
  };
}
