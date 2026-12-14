#!/usr/bin/env bash
# Update the pinned Antigravity input, then use the same switch as nix-up.
set -euo pipefail

if [[ -z "${NIX_USER_CHROOT:-}" || ! /nix -ef "${GOINFRE:-/goinfre/$USER}/nix" ]]; then
  exec "$HOME/.local/bin/nix-enter" "$HOME/.local/bin/agy-ide-update" "$@"
fi

flake="$HOME/dotfiles-terminal"
nix flake update antigravity --flake "$flake"
exec "$flake/homes/elel-yak/bootstrap/goinfre-heal" --force
