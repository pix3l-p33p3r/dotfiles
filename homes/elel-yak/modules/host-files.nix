{ config, lib, pkgs, ... }:
let
  inherit (lib) mkOption types;
  files = lib.mapAttrsToList (dest: f: f // { inherit dest; }) config.home.hostFiles;
  manifest = pkgs.writeText "hm-host-files" (lib.concatMapStrings (f: "${f.dest}\n") files);
in
{
  options.home.hostFiles = mkOption {
    default = { };
    description = ''
      Files read outside nix-user-chroot (GNOME, host systemd, host shells),
      where /nix does not exist and home.file symlinks dangle. Each is copied
      from its store path on activation, so it changes with the generation and
      rolls back with it. Paths are relative to $HOME. Entries removed from
      this set are deleted on the next activation.
    '';
    type = types.attrsOf (
      types.submodule {
        options = {
          source = mkOption { type = types.path; };
          executable = mkOption {
            type = types.bool;
            default = false;
          };
        };
      }
    );
  };

  config.home.activation.hostFiles = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    hostFilesState="$HOME/.local/state/hm-host-files"
    if [[ -f "$hostFilesState" ]] && ! cmp -s ${manifest} "$hostFilesState"; then
      while IFS= read -r rel; do
        run rm -f -- "$HOME/$rel"
      done < <(LC_ALL=C comm -23 "$hostFilesState" ${manifest})
    fi

    installHostFile() {
      local src="$1" dest="$2" mode="$3"
      if [[ ! -L "$dest" && -f "$dest" ]] &&
         [[ "$(stat -c %a -- "$dest")" == "$mode" ]] && cmp -s -- "$src" "$dest"; then
        return
      fi
      run install -D -m "$mode" -T -- "$src" "$dest.hm-new"
      run mv -fT -- "$dest.hm-new" "$dest"
    }
    ${lib.concatMapStrings (f: ''
      installHostFile "${f.source}" "$HOME/"${lib.escapeShellArg f.dest} ${if f.executable then "755" else "644"}
    '') files}
    installHostFile ${manifest} "$hostFilesState" 644
    unset -f installHostFile
  '';
}
