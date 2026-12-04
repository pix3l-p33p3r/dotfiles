#!/usr/bin/env bash
# Offload a command to the discrete AMD Radeon RX 6500 GPU (DRI_PRIME=1).
# Routes Nix profile binaries through nixgl-run (OpenGL + RADV Vulkan + iHD VA-API).
set -euo pipefail
if [[ $# -lt 1 ]]; then
  echo "usage: gpu-run <command> [args...]" >&2
  exit 1
fi
export DRI_PRIME=1
cmd="$1"
if [[ -x "$HOME/.nix-profile/bin/$cmd" ]]; then
  shift
  exec "$HOME/.local/bin/nixgl-run" "$cmd" "$@"
fi
exec "$@"
