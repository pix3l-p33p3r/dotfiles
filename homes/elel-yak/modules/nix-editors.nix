{ pkgs, lib, ... }:
let
  nixEditorSettings = {
    "nix.enableLanguageServer" = true;
    "nix.serverPath" = "nixd";
    "nix.formatterPath" = "nixfmt";
    "nix.serverSettings" = {
      "nixd" = {
        "formatting" = {
          "command" = [ "nixfmt" ];
        };
        "nixpkgs" = {
          "expr" = ''import (builtins.getFlake "/home/elel-yak/dotfiles-terminal").inputs.nixpkgs { }'';
        };
        "options" = {
          "nixos" = {
            "expr" = ''(builtins.getFlake "/home/elel-yak/dotfiles-terminal").nixosConfigurations.alucard.options'';
          };
          "home_manager" = {
            "expr" = ''(builtins.getFlake "/home/elel-yak/dotfiles-terminal").homeConfigurations."elel-yak".options'';
          };
        };
      };
    };
    "direnv.restart.automatic" = true;
  };
  nixVscodeExts = [
    pkgs.vscode-extensions.jnoortheen.nix-ide
    pkgs.vscode-extensions.mkhl.direnv
    pkgs.vscode-extensions.arrterian.nix-env-selector
    (pkgs.writeTextDir "share/vscode/extensions/elel-yak.nix-defaults/package.json" (builtins.toJSON {
      name = "nix-defaults";
      publisher = "elel-yak";
      displayName = "Cluster Nix defaults";
      version = "1.0.0";
      engines.vscode = "^1.80.0";
      contributes.configurationDefaults = nixEditorSettings;
    }))
  ];
in
{
  home.activation.nixEditorsSetup = lib.hm.dag.entryAfter [ "goinfreOffload" "antigravityLaunchers" ] ''
    # The working tree owns Neovim. Adopt it only when the user has no config.
    nvim_src="$HOME/dotfiles-terminal/configs/terminal/nvim/conf"
    nvim_dest="$HOME/.config/nvim"
    if [[ -d "$nvim_src" && ! -e "$nvim_dest" && ! -L "$nvim_dest" ]]; then
      run mkdir -p "$HOME/.config"
      run ln -sT "$nvim_src" "$nvim_dest"
    fi

    install_nix_exts() {
      local ext_dir="$1" ext_pkg ext_name dest versioned current
      run mkdir -p "$ext_dir"
      for ext_pkg in ${lib.concatMapStringsSep " " (p: "${p}/share/vscode/extensions/*") nixVscodeExts}; do
        [ -d "$ext_pkg" ] || continue
        ext_name="''${ext_pkg##*/}"
        dest="$ext_dir/$ext_name"
        current="$(readlink "$dest" || true)"
        if [[ -e "$dest" || -L "$dest" ]]; then
          [[ "$current" == /nix/store/*/share/vscode/extensions/"$ext_name" ]] || continue
        fi
        for versioned in "$dest"-[0-9]*; do
          [[ -d "$versioned" ]] || continue
          [[ -z "$current" ]] || run rm "$dest"
          continue 2
        done
        [[ "$current" == "$ext_pkg" ]] || run ln -sfnT "$ext_pkg" "$dest"
      done
    }

    install_nix_exts "$HOME/.cursor/extensions"
    install_nix_exts "$HOME/.antigravity-ide/extensions"
  '';
}
