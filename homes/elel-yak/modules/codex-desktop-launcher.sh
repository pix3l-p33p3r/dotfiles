#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${NIX_USER_CHROOT:-}" || ! /nix -ef "${GOINFRE:-/goinfre/$USER}/nix" ]]; then
  exec "$HOME/.local/bin/nix-enter" "$HOME/.local/bin/codex-desktop" "$@"
fi

export GOINFRE="${GOINFRE:-/goinfre/$USER}"
export CODEX_HOME="${GOINFRE}/codex"
# Home Manager migrates known links. Preserve links to other profiles.
if [[ -L "$HOME/.codex" ]]; then
  echo "codex-desktop: $HOME/.codex is a symlink. Check its target before starting Codex." >&2
  exit 1
fi
mkdir -p "$CODEX_HOME"
export SHELL=/bin/bash
export XDG_DATA_DIRS="$HOME/.nix-profile/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
if [[ -d "$HOME/.nix-profile/etc/fonts" ]]; then
  export FONTCONFIG_PATH="$HOME/.nix-profile/etc/fonts:${FONTCONFIG_PATH:-/etc/fonts}"
fi
exec "$HOME/.nix-profile/bin/nixGLIntel" "$HOME/.nix-profile/bin/codex-desktop" "$@"
