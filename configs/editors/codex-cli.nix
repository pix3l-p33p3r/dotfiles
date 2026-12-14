{
  lib,
  stdenvNoCC,
  fetchurl,
}:

# Official musl *package* (not the bare binary). Includes codex-resources/,
# codex-path/, and helpers. The bare `codex-*-musl.tar.gz` binary exits with
# "this CLI has no complete local package".
let
  version = "0.177.0";
  system = stdenvNoCC.hostPlatform.system;
  src =
    {
      x86_64-linux = fetchurl {
        url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-x86_64-unknown-linux-musl.tar.gz";
        hash = "sha256-e/jiT840rEYbS0/rmQMIMe0IPuOcOjJvqt9Xt17vrhQ=";
      };
      aarch64-linux = fetchurl {
        url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-package-aarch64-unknown-linux-musl.tar.gz";
        hash = "sha256-RwFXgABD1h7bf0EaAGFDrAlQyLw8riIE5yffjltl3u0=";
      };
    }
    .${system} or (throw "codex-cli: unsupported system ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "codex";
  inherit version;

  inherit src;

  sourceRoot = ".";
  dontBuild = true;
  dontConfigure = true;
  # Musl static binaries + bundled libs — leave them alone.
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    # Preserve the package layout the binary expects next to bin/codex.
    cp -a bin codex-package.json codex-path codex-resources "$out/"
    runHook postInstall
  '';

  meta = with lib; {
    description = "OpenAI Codex CLI (official musl package)";
    homepage = "https://github.com/openai/codex";
    license = licenses.asl20;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "codex";
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
  };
}
