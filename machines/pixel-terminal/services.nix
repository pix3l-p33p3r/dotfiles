{ lib, pkgs, ... }:
{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # Auth is interactive: `sudo tailscale up` (do not commit auth keys).
  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  # Port used by Terminal ttyd / common SSH forward experiments.
  networking.firewall.allowedTCPPorts = lib.mkAfter [
    22
    1986
  ];

  environment.systemPackages = with pkgs; [
    tailscale
    openssh
  ];
}
