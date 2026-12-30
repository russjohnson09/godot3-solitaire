#!/bin/sh
# Serve one file over HTTP on the LAN (with a QR to scan) - the debug
# APK delivery path. Stops on Ctrl-C.
#
#   ./scripts/serve-file.sh godot/solitaire_godot3/dist/klondike-debug.apk
set -eu
cd "$(dirname "$0")/.."
exec cargo run --quiet --manifest-path rust/tools/Cargo.toml \
    --bin serve-file -- "$@"
