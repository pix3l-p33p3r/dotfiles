#!/usr/bin/env bash
# GNOME/X11 per-window opacity via _NET_WM_WINDOW_OPACITY.
# Picom cannot run here: mutter (gnome-shell) already owns compositing.
# Must be a real host file (home.hostFiles) — GNOME autostart is outside nix-user-chroot.
set -euo pipefail

OPACITY_PERCENT="${WINDOW_OPACITY_PERCENT:-80}"
INTERVAL_SEC="${WINDOW_OPACITY_INTERVAL:-2}"
XPROP="${XPROP:-/usr/bin/xprop}"
# Match either WM_CLASS instance or class (StartupWMClass values from desktop.nix).
CLASS_REGEX='^(Cursor|cursor|grok-bot|antigravity|antigravity-ide)$'
PIDFILE="${XDG_RUNTIME_DIR:-/tmp}/window-opacity-${USER}.pid"
OPACITY_CARD=$((0xffffffff * OPACITY_PERCENT / 100))

usage() {
  echo "usage: window-opacity [daemon|once|stop]" >&2
  exit 2
}

need_xprop() {
  if [[ ! -x $XPROP ]]; then
    echo "window-opacity: missing $XPROP (install x11-utils)" >&2
    exit 1
  fi
}

window_ids() {
  local out
  out=$("$XPROP" -root _NET_CLIENT_LIST 2>/dev/null || true)
  grep -oE '0x[0-9a-fA-F]+' <<<"$out" || true
}

wm_class_pair() {
  local wid=$1 line
  line=$("$XPROP" -id "$wid" WM_CLASS 2>/dev/null || true)
  # WM_CLASS(STRING) = "instance", "Class"
  if [[ $line =~ \"([^\"]*)\",\ \"([^\"]*)\" ]]; then
    printf '%s\n%s\n' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
  fi
}

class_matches() {
  local name=$1
  [[ $name =~ $CLASS_REGEX ]]
}

current_opacity() {
  local wid=$1 line
  line=$("$XPROP" -id "$wid" _NET_WM_WINDOW_OPACITY 2>/dev/null || true)
  if [[ $line =~ =[[:space:]]*([0-9]+) ]]; then
    echo "${BASH_REMATCH[1]}"
  else
    echo ""
  fi
}

set_opacity() {
  local wid=$1
  "$XPROP" -id "$wid" -f _NET_WM_WINDOW_OPACITY 32c -set _NET_WM_WINDOW_OPACITY "$OPACITY_CARD" >/dev/null 2>&1 || true
}

apply_once() {
  local wid name cur
  for wid in $(window_ids); do
    while IFS= read -r name; do
      [[ -n $name ]] || continue
      if class_matches "$name"; then
        cur=$(current_opacity "$wid")
        if [[ $cur != "$OPACITY_CARD" ]]; then
          set_opacity "$wid"
        fi
        break
      fi
    done < <(wm_class_pair "$wid")
  done
}

stop_daemon() {
  if [[ -f $PIDFILE ]]; then
    local old
    old=$(<"$PIDFILE" || true)
    if [[ -n ${old:-} ]] && kill -0 "$old" 2>/dev/null; then
      kill "$old" 2>/dev/null || true
    fi
    rm -f "$PIDFILE"
  fi
}

run_daemon() {
  need_xprop
  if [[ -z ${DISPLAY:-} ]]; then
    echo "window-opacity: DISPLAY unset" >&2
    exit 1
  fi
  if [[ -f $PIDFILE ]]; then
    local old
    old=$(<"$PIDFILE" || true)
    if [[ -n ${old:-} ]] && kill -0 "$old" 2>/dev/null; then
      # Already running for this user/session.
      exit 0
    fi
  fi
  echo $$ >"$PIDFILE"
  trap 'rm -f "$PIDFILE"' EXIT
  while true; do
    apply_once || true
    sleep "$INTERVAL_SEC"
  done
}

cmd=${1:-daemon}
need_xprop
case "$cmd" in
  daemon) run_daemon ;;
  once) apply_once ;;
  stop) stop_daemon ;;
  *) usage ;;
esac
