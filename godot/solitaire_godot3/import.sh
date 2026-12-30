#!/bin/sh
# Import assets into Godot 3's .import cache (generates the
# .stex/.sample/.fontdata binaries the sidecars point at). Runs the
# editor once and quits; needs a display (use xvfb-run headless on CI).
set -eu
cd "$(dirname "$0")"
GODOT3="${GODOT3:-godot3}"
exec "$GODOT3" --path . --editor --quit --audio-driver Dummy --video-driver GLES2 "$@"
