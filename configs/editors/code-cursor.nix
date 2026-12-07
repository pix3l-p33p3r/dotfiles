{ lib, appimageTools, fetchurl }:

let
  pname = "cursor";
  version = "3.33.23";
  # Stable. To bump: GET
  # https://api2.cursor.sh/updates/api/download/stable/linux-x64/cursor
  # Do not pass Chromium switches Cursor does not list. 3.33 throws
  # Object.onUnknownOption, and a closed stderr turns that warn into
  # the "write EPIPE" main-process dialog. GPU flags stay off the argv;
  # --no-sandbox stays, because this kernel has no setuid chrome-sandbox.
  commit = "2e11a4762cfadb754c867325465bb36973a214ed";

  src = fetchurl {
    url = "https://downloads.cursor.com/production/${commit}/linux/x64/Cursor-${version}-x86_64.AppImage";
    hash = "sha256-OUxFphI3ihFnW5zZQ0wxkWMbFzQhNcIPOaEMjmSuBDw=";
  };

  appimageContents = appimageTools.extractType2 {
    inherit pname version src;
  };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraPkgs = pkgs: (appimageTools.defaultFhsEnvArgs.multiPkgs pkgs) ++ (with pkgs; [
    libxshmfence
    libsecret
    libnotify
    zsh
  ]);

  extraInstallCommands = ''
    install -Dm444 ${appimageContents}/cursor.desktop -t $out/share/applications || true
    if [ -f $out/share/applications/cursor.desktop ]; then
      sed -i 's|^Exec=.*|Exec=cursor %F|' $out/share/applications/cursor.desktop
    fi

    if [ -d ${appimageContents}/usr/share/icons ]; then
      mkdir -p $out/share
      cp -r ${appimageContents}/usr/share/icons $out/share/
    elif [ -f ${appimageContents}/cursor.png ]; then
      install -Dm644 ${appimageContents}/cursor.png \
        $out/share/pixmaps/cursor.png
    fi

    # Cluster Electron: no setuid chrome-sandbox under AppArmor + this kernel.
    mv $out/bin/cursor $out/bin/.cursor-wrapped
    cat > $out/bin/cursor <<'WRAPPER'
#!/bin/sh
exec "$(dirname "$0")/.cursor-wrapped" --no-sandbox "$@"
WRAPPER
    chmod +x $out/bin/cursor
  '';

  meta = with lib; {
    description = "Cursor AI code editor";
    homepage = "https://cursor.com";
    license = licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "cursor";
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
  };
}
