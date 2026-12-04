#!/usr/bin/env bash
exec "$HOME/.local/bin/nixgl-run" cursor \
  --ignore-gpu-blocklist \
  --enable-gpu-rasterization \
  --enable-zero-copy \
  "$@"
