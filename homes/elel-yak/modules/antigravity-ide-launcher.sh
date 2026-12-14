#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${NIX_USER_CHROOT:-}" || ! /nix -ef "${GOINFRE:-/goinfre/$USER}/nix" ]]; then
  exec "$HOME/.local/bin/nix-enter" "$HOME/.local/bin/antigravity-ide" "$@"
fi

export SHELL=/bin/bash
export GTK_USE_PORTAL=0
export XDG_DATA_DIRS="$HOME/.nix-profile/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
export GSETTINGS_SCHEMA_DIR='@schemas@'
if [[ -d "$HOME/.nix-profile/etc/fonts" ]]; then
  export FONTCONFIG_PATH="$HOME/.nix-profile/etc/fonts:${FONTCONFIG_PATH:-/etc/fonts}"
fi
exec "$HOME/.nix-profile/bin/nixGLIntel" '@ide@/bin/antigravity-ide' --no-sandbox --ignore-gpu-blocklist "$@"
