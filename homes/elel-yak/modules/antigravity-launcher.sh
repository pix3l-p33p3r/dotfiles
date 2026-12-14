#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${NIX_USER_CHROOT:-}" || ! /nix -ef "${GOINFRE:-/goinfre/$USER}/nix" ]]; then
  exec "$HOME/.local/bin/nix-enter" "$HOME/.local/bin/antigravity" "$@"
fi

export SHELL=/bin/bash
export XDG_DATA_DIRS="$HOME/.nix-profile/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
if [[ -d "$HOME/.nix-profile/etc/fonts" ]]; then
  export FONTCONFIG_PATH="$HOME/.nix-profile/etc/fonts:${FONTCONFIG_PATH:-/etc/fonts}"
fi
exec "$HOME/.nix-profile/bin/nixGLIntel" "$HOME/.nix-profile/bin/antigravity" "$@"
