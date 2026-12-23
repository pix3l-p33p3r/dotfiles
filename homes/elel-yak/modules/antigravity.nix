{ pkgs, lib, antigravity, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  agy = antigravity.packages.${system};
  schemas = import ./desktop-schemas.nix { inherit pkgs; };
  ideModules = "${agy.antigravity-ide}/opt/antigravity/resources/app/node_modules";
  # The native addon crashes inside the cluster's nested FHS namespace. Parcel's
  # matching upstream WASM build uses fs.watch and implements its snapshot API.
  watcherArchive = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@parcel/watcher-wasm/-/watcher-wasm-2.5.1.tgz";
    hash = "sha512-RJxlQQLkaMMIuWRozy+z2vEqbaQlCuaCgVZIUCzQLYggY22LZbP5Y1+ia+FD724Ids9e+XIyOLXLrLgQSHIthw==";
  };
  watcher = pkgs.runCommand "antigravity-parcel-watcher-wasm" { } ''
    test -f ${ideModules}/@parcel/watcher/package.json
    test -f ${ideModules}/micromatch/package.json
    test -f ${ideModules}/is-glob/package.json
    mkdir "$out"
    tar -xzf ${watcherArchive} --strip-components=1 -C "$out"
    # The IDE uses a default ESM import. Parcel's CommonJS entry supports
    # that import as well as require(), matching the native package.
    echo '{"name":"@parcel/watcher","main":"index.cjs"}' > "$out/package.json"
  '';
  ide = agy.antigravity-fhs.overrideAttrs (old: {
    # Inside FHS the host timezone symlink can point outside /usr/share.
    extraPreBwrapCmds = (old.extraPreBwrapCmds or "") + ''
      etc_ignored+=(/etc/localtime)
    '';
    extraBwrapArgs = (old.extraBwrapArgs or [ ]) ++ [
      "--ro-bind-try /etc/localtime /etc/localtime"
      "--ro-bind ${watcher} ${ideModules}/@parcel/watcher"
    ];
  });
  # Hub 2.42.0 ships antigravity-app. Flake 1559d33 wraps $out/bin/antigravity-app.
  # Same cluster flags as Chrome: no setuid sandbox, GPU on.
  # Do not pass ozone-platform-hint — Electron 39 rejects it as unknown.
  flags = [
    "--no-sandbox"
    "--ignore-gpu-blocklist"
    "--enable-gpu-rasterization"
    "--enable-zero-copy"
  ];
  wrap =
    {
      name,
      package,
      bin ? name,
    }:
    pkgs.symlinkJoin {
      inherit name;
      paths = [ package ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapBin="$out/bin/${bin}"
        if [ ! -e "$wrapBin" ] && [ -e "$out/bin/antigravity-app" ]; then
          wrapBin="$out/bin/antigravity-app"
        fi
        wrapProgram "$wrapBin" \
          --set GSETTINGS_SCHEMA_DIR ${schemas} \
          ${lib.concatMapStringsSep " " (f: "--add-flags ${lib.escapeShellArg f}") flags}
        if [ ! -e "$out/bin/${name}" ]; then
          ln -s "$(basename "$wrapBin")" "$out/bin/${name}"
        fi
      '';
    };
in
{
  home.packages = [
    agy.antigravity-cli
    (wrap {
      name = "antigravity";
      package = agy.antigravity;
    })
    (wrap {
      name = "antigravity-ide";
      package = ide;
      bin = "antigravity-ide";
    })
  ];

  # Real launchers under ~/.local — GNOME starts outside the chroot.
  home.hostFiles = {
    ".local/bin/antigravity" = {
      source = ./antigravity-launcher.sh;
      executable = true;
    };
    ".local/bin/antigravity-ide" = {
      source = pkgs.replaceVars ./antigravity-ide-launcher.sh { inherit ide schemas; };
      executable = true;
    };
    ".local/bin/agy-ide-update" = {
      source = ./agy-ide-update.sh;
      executable = true;
    };
    ".local/share/applications/antigravity-ide.desktop".source = ./antigravity-ide.desktop;
  };

  # IDE user data + extensions live on goinfre (home is ~5G).
  home.activation.antigravityLaunchers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run bash ${./offload-directory.sh} "$HOME/.antigravity-ide" /goinfre/elel-yak/antigravity-ide link
    run bash ${./offload-directory.sh} "$HOME/.config/Antigravity IDE" "/goinfre/elel-yak/config/Antigravity IDE" link
  '';
}
