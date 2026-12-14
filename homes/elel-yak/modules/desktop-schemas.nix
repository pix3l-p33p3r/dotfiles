{ pkgs }:
# GSETTINGS_SCHEMA_DIR accepts one directory. Electron needs both GNOME's
# desktop preferences and GTK's file chooser inside the FHS environment.
pkgs.runCommand "electron-desktop-schemas" { } ''
  mkdir -p schemas "$out"
  ln -s ${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/*/glib-2.0/schemas/*.xml schemas/
  ln -s ${pkgs.gtk3}/share/gsettings-schemas/*/glib-2.0/schemas/*.xml schemas/
  test -f schemas/org.gtk.Settings.FileChooser.gschema.xml
  ${pkgs.glib.dev}/bin/glib-compile-schemas --strict --targetdir="$out" schemas
''
