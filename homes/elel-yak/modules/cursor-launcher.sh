#!/usr/bin/env bash
# nixGL provides the host GPU libs. Do not add Chromium switches here.
# Cursor 3.33 treats unknown switches as product options and crashes
# (onUnknownOption -> console.warn -> write EPIPE) when stderr is not a tty.
exec "$HOME/.local/bin/nixgl-run" cursor "$@"
