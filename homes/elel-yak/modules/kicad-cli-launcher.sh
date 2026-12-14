#!/bin/sh
# Host KiCad must use host libraries, even inside a nixGL-launched terminal.
exec /usr/bin/env \
  -u LD_LIBRARY_PATH \
  -u LD_PRELOAD \
  -u LIBGL_DRIVERS_PATH \
  -u LIBVA_DRIVERS_PATH \
  -u __EGL_VENDOR_LIBRARY_FILENAMES \
  -u VK_DRIVER_FILES \
  -u VK_ICD_FILENAMES \
  /usr/bin/kicad-cli "$@"
