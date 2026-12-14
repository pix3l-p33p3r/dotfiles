#!/usr/bin/env bash
# Free ephemeral Lean/Rust toolchains, Nix store bloat, and regenerable caches.
set -euo pipefail

HYNIX_ELAN="${HYNIX_ELAN:-/media/elel-yak/hynix256/toolchains/elan}"
GOINFRE_DIR="${GOINFRE:-/goinfre/$USER}"
GOINFRE_ELAN="$GOINFRE_DIR/elan"
GOINFRE_RUSTUP="$GOINFRE_DIR/rustup"

usage() {
  echo "usage: toolchain-gc {lean|rust|nix|all|status}"
  echo "  lean   — wipe elan toolchains (hynix + leftover goinfre)"
  echo "  rust   — remove .devenv/.direnv in the current project"
  echo "  nix    — collect unreferenced Nix store paths (keep rollback generations)"
  echo "  all    — lean + rust + nix"
  echo "  status — disk use of home, goinfre, and toolchain dirs"
}

status() {
  du -sh "$HYNIX_ELAN" "$GOINFRE_ELAN" "$GOINFRE_RUSTUP" \
    "$GOINFRE_DIR/cargo" "$GOINFRE_DIR/nix" "$GOINFRE_DIR/cache" \
    .devenv .direnv 2>/dev/null || true
  df -h "$HOME" "$GOINFRE_DIR" /media/elel-yak/hynix256 2>/dev/null || true
}

gc_lean() {
  echo "wiping lean toolchains…"
  rm -rf "$HYNIX_ELAN/toolchains" "$HYNIX_ELAN/tmp" \
    "$GOINFRE_ELAN/toolchains" "$GOINFRE_ELAN/tmp"
  echo "lean toolchains removed (elan launcher kept if any)"
}

gc_rust() {
  echo "dropping local devenv/direnv roots…"
  rm -rf .devenv .direnv
}

gc_nix() {
  echo "collecting unreferenced Nix store paths…"
  nix-collect-garbage
}

cmd="${1:-}"
case "$cmd" in
  lean) gc_lean ;;
  rust) gc_rust ;;
  nix) gc_nix ;;
  all) gc_lean; gc_rust; gc_nix ;;
  status) status ;;
  *) usage; exit 1 ;;
esac
