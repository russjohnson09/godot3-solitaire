#!/bin/sh
# Capture the deterministic Klondike screenshots into
# godot/solitaire_godot3/screenshots/klondike/. Runs inside
# Dockerfile.visual (visual.yml) but works on any machine with
# godot, cargo and xvfb - output is only byte-stable inside the
# pinned image (llvmpipe + pinned FreeType).
set -eu
cd "$(dirname "$0")/../godot/solitaire_godot3"

# The board scene loads KlondikeCore via the gdnlib - the lib must
# exist before the editor scan and the capture.
(cd rust && cargo build --no-default-features)
cp rust/target/debug/libsolitaire_godot3.so bin/

# .import/ is not committed; the editor scan regenerates it (Godot 3
# never exits on its own - timeout kills it, exit 124 is OK).
xvfb-run -a timeout -k 10 120 godot -e --no-window --path . || [ $? -eq 124 ]
[ -n "$(ls -A .import)" ]

xvfb-run -a -s "-screen 0 1480x1000x24" godot \
    --rendering-driver opengl3 --audio-driver Dummy \
    --resolution 1280x800 --path . \
    res://tools/capture_klondike_screenshots.tscn
