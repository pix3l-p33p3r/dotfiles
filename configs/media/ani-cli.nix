{ pkgs, ... }:
{
  # Slim ani-cli + player/downloader deps for cluster and alucard.
  # Follow the shared nixpkgs pin now that it includes the hianime release.
  # hls.aniwatch.al serves a Cloudflare Origin cert (curl 60); skip TLS
  # verify on scrape + mpv until the CDN presents a public cert.
  home.packages = with pkgs; [
    mpv
    yt-dlp
    (ani-cli.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace ani-cli \
          --replace-fail '$curl_exe -sL -A "$agent"' '$curl_exe -k -sL -A "$agent"'
      '';
      postFixup = (old.postFixup or "") + ''
        wrapProgram $out/bin/ani-cli \
          --set ANI_CLI_PLAYER_FLAGS "--tls-verify=no"
      '';
    }))
  ];
}
