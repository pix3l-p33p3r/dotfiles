{ pkgs, lib, ... }:
let
  nixEditorSettings = builtins.toJSON {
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
  nixSettingsFile = pkgs.writeText "nix-editor-settings.json" nixEditorSettings;
  nvimConf = ../../../configs/terminal/nvim/conf;
  nixVscodeExts = [
    pkgs.vscode-extensions.jnoortheen.nix-ide
    pkgs.vscode-extensions.mkhl.direnv
    pkgs.vscode-extensions.arrterian.nix-env-selector
  ];
in
{
  # Sync Neovim Nix LSP/treesitter/linter files, install Nix/direnv extensions
  # declaratively via Nix, and merge Nix LSP settings into Cursor + Antigravity IDE.
  home.activation.nixEditorsSetup = lib.hm.dag.entryAfter [ "goinfreOffload" "antigravityLaunchers" ] ''
    # 1. Sync Nix-specific Neovim Lua files into ~/.config/nvim
    if [ -d "$HOME/.config/nvim/lua" ]; then
      mkdir -p "$HOME/.config/nvim/lua/config" "$HOME/.config/nvim/lua/plugins"
      cp -f "${nvimConf}/lua/config/lsp.lua" "$HOME/.config/nvim/lua/config/lsp.lua"
      cp -f "${nvimConf}/lua/plugins/syntax-highlighting.lua" "$HOME/.config/nvim/lua/plugins/syntax-highlighting.lua"
      cp -f "${nvimConf}/lua/plugins/nix-lint.lua" "$HOME/.config/nvim/lua/plugins/nix-lint.lua"
      chmod u+w "$HOME/.config/nvim/lua/config/lsp.lua" \
        "$HOME/.config/nvim/lua/plugins/syntax-highlighting.lua" \
        "$HOME/.config/nvim/lua/plugins/nix-lint.lua" 2>/dev/null || true
    fi

    # 2. Merge Nix LSP/formatter/direnv settings into Cursor + Antigravity IDE
    merge_settings() {
      local target="$1"
      mkdir -p "$(dirname "$target")"
      if [ -f "$target" ] && [ -s "$target" ]; then
        local tmp="$target.hm-tmp"
        if ${pkgs.jq}/bin/jq -s '.[0] * .[1]' "$target" "${nixSettingsFile}" > "$tmp" 2>/dev/null; then
          mv "$tmp" "$target"
        else
          rm -f "$tmp"
        fi
      else
        cp -f "${nixSettingsFile}" "$target"
        chmod u+w "$target"
      fi
    }

    merge_settings "$HOME/.config/Cursor/User/settings.json"
    merge_settings "$HOME/.config/Antigravity IDE/User/settings.json"

    # 3. Symlink Nix-managed VS Code extensions into Cursor + Antigravity IDE
    install_nix_exts() {
      local ext_dir="$1"
      mkdir -p "$ext_dir"
      for ext_pkg in ${lib.concatMapStringsSep " " (p: "${p}/share/vscode/extensions/*") nixVscodeExts}; do
        [ -d "$ext_pkg" ] || continue
        local ext_name
        ext_name="$(basename "$ext_pkg")"
        # Skip if a marketplace version of the same publisher.name already exists as a real dir
        if ls -d "$ext_dir/$ext_name"* >/dev/null 2>&1 && [ ! -L "$ext_dir/$ext_name" ]; then
          continue
        fi
        ln -sfn "$ext_pkg" "$ext_dir/$ext_name"
      done
    }

    install_nix_exts "$HOME/.cursor/extensions"
    install_nix_exts "$HOME/.antigravity-ide/extensions"
  '';
}
