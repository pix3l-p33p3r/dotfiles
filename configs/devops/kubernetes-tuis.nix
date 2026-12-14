{ lib, stdenvNoCC, fetchurl, autoPatchelfHook }:
{
  sofka = stdenvNoCC.mkDerivation rec {
    pname = "sofka";
    version = "0.44.1";
    src = fetchurl {
      url = "https://github.com/nklmilojevic/sofka/releases/download/v${version}/sofka-v${version}-x86_64-unknown-linux-musl.tar.gz";
      sha256 = "7ed143aa4c32556a90e9e4f5838e322eb51f3313c42d69ef02346a726104fc7b";
    };
    sourceRoot = ".";
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      install -Dm755 sofka "$out/bin/sofka"
      mkdir -p "$out/share/licenses/sofka"
      cp LICENSE-* MUSL-LICENSE.txt RUST-LICENSES.html THIRD-PARTY-LICENSES.txt "$out/share/licenses/sofka/"
      runHook postInstall
    '';
    meta = {
      description = "Async Kubernetes terminal interface";
      homepage = "https://github.com/nklmilojevic/sofka";
      license = with lib.licenses; [ mit asl20 ];
      platforms = [ "x86_64-linux" ];
      mainProgram = "sofka";
    };
  };

  lazykube = stdenvNoCC.mkDerivation rec {
    pname = "lazykube";
    version = "0.10.3";
    src = fetchurl {
      url = "https://github.com/TNK-Studio/lazykube/releases/download/v${version}/lazykube_linux_amd64.tar.gz";
      sha256 = "2854777fa3b810195f9bdca73a0a22d5ac0de0c09c24898ed14e0977dfba593c";
    };
    nativeBuildInputs = [ autoPatchelfHook ];
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      install -Dm755 lazykube "$out/bin/lazykube"
      install -Dm644 LICENSE "$out/share/licenses/lazykube/LICENSE"
      runHook postInstall
    '';
    meta = {
      description = "Terminal UI for Kubernetes";
      homepage = "https://github.com/TNK-Studio/lazykube";
      license = lib.licenses.asl20;
      platforms = [ "x86_64-linux" ];
      mainProgram = "lazykube";
    };
  };
}
