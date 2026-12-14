{ config, lib, pkgs, ... }:
let
  sshConfig = pkgs.writeText "hm-ssh-config" ''
    # Managed by Home Manager (pixel-terminal / droid) — do not edit directly

    Host github.com
        Hostname ssh.github.com
        Port 443
        User git
        IdentityFile ~/.ssh/id_ed25519
        IdentitiesOnly yes
        ForwardAgent yes

    Host *
        ForwardAgent yes
        IdentityFile ~/.ssh/id_mldsa44_ed25519
        AddKeysToAgent yes
        ServerAliveInterval 30
        ServerAliveCountMax 3
  '';
in
{
  home.activation.ensureSshDir = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    $DRY_RUN_CMD mkdir -p "${config.home.homeDirectory}/.ssh"
    $DRY_RUN_CMD chmod 700 "${config.home.homeDirectory}/.ssh" || true
  '';

  home.activation.installSshConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD install -m 600 ${sshConfig} "${config.home.homeDirectory}/.ssh/config"
  '';

  home.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/ssh-agent";

  services.ssh-agent.enable = true;
}
