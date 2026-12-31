#!/bin/sh
# Build a debug-signed APK that installs SIDE-BY-SIDE with a release
# install: package/unique_name is suffixed with .debug and the label
# is prefixed with "Debug " so Android treats it as a different app
# and the debug/release signing keys never conflict. export_presets.cfg
# is restored when the script exits, however it ends.
#
# Needs: Godot 3.6 on PATH (or GODOT3), matching export templates in
# %APPDATA%/Godot/templates, the Android SDK + a debug keystore wired
# in editor settings, and an NDK under ANDROID_NDK_HOME or the SDK.
set -eu
cd "$(dirname "$0")/../godot/solitaire_godot3"

GODOT_BIN="${GODOT3:-godot}"
OUT="dist/klondike-debug.apk"

cp export_presets.cfg export_presets.cfg.bak
trap 'mv export_presets.cfg.bak export_presets.cfg' EXIT

sed -i \
    's|package/unique_name="dev.solitaire.klondike"|package/unique_name="dev.solitaire.klondike.debug"|;
     s|package/name="Klondike Solitaire"|package/name="Debug Klondike Solitaire"|' \
    export_presets.cfg

NO_DEFAULT_FEATURES=1 sh ./build.sh --android

mkdir -p dist
"$GODOT_BIN" --no-window --path . --export-debug "Android" "$OUT"
echo "wrote $OUT (package dev.solitaire.klondike.debug)"
