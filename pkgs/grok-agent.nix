{
  lib,
  stdenvNoCC,
  fetchurl,
  writeShellScript,
  linkFarm,
}:
let
  grokVersion = "2.0.15";
  system = stdenvNoCC.hostPlatform.system;
  src =
    {
      x86_64-linux = fetchurl {
        url = "https://x.ai/cli/unified/agent-host-${grokVersion}-linux-x86_64";
        executable = true;
        hash = "sha256-GT0akNKwfNayVbLcG82tS0D68lqKFllJsvivHp8LcZ8=";
      };
      aarch64-linux = fetchurl {
        url = "https://x.ai/cli/unified/agent-host-${grokVersion}-linux-aarch64";
        executable = true;
        hash = "sha256-l6si1ET/OjDsesVN1RtS62r4vIZnkSLE1nC+SY79jrc=";
      };
    }
    .${system} or (throw "grok-agent: unsupported system ${system}");
  grok = writeShellScript "grok-agent" ''
    export GROK_DISABLE_AUTOUPDATER=1
    exec ${src} "$@"
  '';
in
linkFarm "grok-agent-${grokVersion}" (
  map (name: {
    name = "bin/${name}";
    path = grok;
  }) [ "agent-host" "agent" "cursor-agent" "grok" ]
)
