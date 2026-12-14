{ pkgs, lib, codex-desktop-linux, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  desktop = codex-desktop-linux.packages.${system}.codex-desktop;
  # Record the upstream filename in both manifests. Its Nix store prefix
  # would otherwise keep the installer alive in every desktop generation.
  codexDesktopPkg = desktop.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      substituteInPlace "$out/opt/codex-desktop/"{.codex-linux/build-info,resources/codex-linux-build-info}.json \
        --replace-fail '"fileName": "${builtins.baseNameOf (toString desktop.upstreamDeb)}"' '"fileName": "${desktop.upstreamDeb.name}"'
    '';
    disallowedReferences = [ desktop.upstreamDeb ];
  });
  # Cluster Electron flags. No setuid sandbox. GPU stays on (same as Chrome).
  flags = [
    "--no-sandbox"
    "--ignore-gpu-blocklist"
    "--enable-gpu-rasterization"
    "--enable-zero-copy"
  ];
  schemas = import ./desktop-schemas.nix { inherit pkgs; };
  codexDesktopWrapped = pkgs.symlinkJoin {
    name = "codex-desktop";
    paths = [ codexDesktopPkg ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/codex-desktop" \
        --set GSETTINGS_SCHEMA_DIR ${schemas} \
        ${lib.concatMapStringsSep " " (f: "--add-flags ${lib.escapeShellArg f}") flags}
    '';
  };
in
{
  home.packages = [
    (pkgs.callPackage ../../../configs/editors/codex-cli.nix { }) # OpenAI Codex CLI
    codexDesktopWrapped # Codex / ChatGPT Desktop (`codex-desktop`)
  ];

  # Real launcher + .desktop under ~/.local (GNOME runs outside nix-user-chroot).
  home.hostFiles = {
    ".local/bin/codex-desktop" = {
      source = ./codex-desktop-launcher.sh;
      executable = true;
    };
    ".local/share/applications/codex-desktop.desktop".source = ./codex-desktop.desktop;
    ".local/share/icons/hicolor/256x256/apps/codex-desktop.png".source =
      "${codexDesktopPkg}/share/icons/hicolor/256x256/apps/codex-desktop.png";
  };

  # Keep ~/.codex and Electron profile data on goinfre (home quota is ~5G).
  home.activation.codexLaunchers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # Codex requires a real CODEX_HOME for writable SQLite queues.
    run bash ${./offload-directory.sh} "$HOME/.codex" /goinfre/elel-yak/codex retire
    run bash ${./offload-directory.sh} "$HOME/.config/Codex" /goinfre/elel-yak/config/Codex link
    run mkdir -p "/goinfre/elel-yak/config/ChatGPT Community"
  '';
}
