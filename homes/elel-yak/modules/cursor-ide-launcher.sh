#!/usr/bin/env bash
# Open the classic editor even when the last active window was Agents.
exec "$HOME/.local/bin/nixgl-run" cursor --classic --new-window "$@"
