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
  echo "  rust   — drop .devenv/.direnv GC roots here + nix-collect-garbage -d"
  echo "  nix    — prune old generations, run nix-collect-garbage -d, nix store optimise, and clear regenerable caches"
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
  if command -v nix-collect-garbage >/dev/null; then
    nix-collect-garbage -d
  else
    echo "nix-collect-garbage not found" >&2
  fi
  if [[ -d "$GOINFRE_RUSTUP" ]]; then
    rm -rf "$GOINFRE_RUSTUP"
    echo "removed $GOINFRE_RUSTUP"
  fi
}

gc_nix() {
  echo "pruning stale build roots and regenerable caches…"
  rm -rf /tmp/home-manager-build.* \
    "$GOINFRE_DIR/cache/google-chrome" \
    "$GOINFRE_DIR/cache/nix/tarball-cache-v2" \
    "$GOINFRE_DIR/codex/.tmp" 2>/dev/null || true
  if command -v home-manager >/dev/null; then
    home-manager expire-generations "-0 days" 2>/dev/null || true
  fi
  if command -v nix-collect-garbage >/dev/null; then
    nix-collect-garbage -d
  else
    echo "nix-collect-garbage not found" >&2
  fi
  if command -v nix >/dev/null; then
    echo "optimising nix store (hard-linking duplicates)…"
    nix store optimise 2>/dev/null || true
  fi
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
