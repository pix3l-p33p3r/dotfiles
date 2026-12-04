#!/usr/bin/env bash
# Run a Nix profile binary under nixGLIntel (OpenGL + Vulkan + Intel iHD VA-API),
# inside nix-user-chroot.
# Usage: nixgl-run <profile-bin-name> [args...]
# GNOME calls this from outside the chroot; we re-enter, then nixGLIntel.
set -euo pipefail
name="${1:?profile bin name}"
shift
if [[ -z "${NIX_USER_CHROOT:-}" ]]; then
  exec "$HOME/.local/bin/nix-enter" "$HOME/.local/bin/nixgl-run" "$name" "$@"
fi
gl="$HOME/.nix-profile/bin/nixGLIntel"
bin="$HOME/.nix-profile/bin/$name"
if [[ ! -x "$gl" || ! -x "$bin" ]]; then
  echo "nixgl-run: missing $gl or $bin" >&2
  exit 127
fi

# Expose Nix Mesa Vulkan ICDs (AMD RX 6500 RADV + Intel UHD 770 ANV) for Nix
# glibc binaries only — never set globally so host Ubuntu binaries aren't broken.
mesa_dir=$(grep -o '/nix/store/[^:]*-mesa-[^:/]*' "$gl" | head -1 || true)
if [[ -n "$mesa_dir" && -d "$mesa_dir/share/vulkan/icd.d" ]]; then
  vk_icds="$mesa_dir/share/vulkan/icd.d/radeon_icd.x86_64.json:$mesa_dir/share/vulkan/icd.d/intel_icd.x86_64.json"
  export VK_DRIVER_FILES="$vk_icds"
  export VK_ICD_FILENAMES="$vk_icds"
fi

# Route VA-API video decode to Intel UHD 770 (iHD: H.264/HEVC/VP9/AV1).
# AMD RX 6500 (Navi 24) has no hardware VCN decode engine.
ihd_dri=$(grep -o '/nix/store/[^:]*intel-media-driver-[^:]*' "$gl" | head -1 || true)
if [[ -n "$ihd_dri" && -d "$ihd_dri" ]]; then
  exec "$gl" /usr/bin/env LIBVA_DRIVER_NAME=iHD LIBVA_DRIVERS_PATH="$ihd_dri" "$bin" "$@"
fi

exec "$gl" "$bin" "$@"
