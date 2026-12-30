#!/bin/sh
# Capture the deterministic Klondike screenshots into
# godot/solitaire_godot3/screenshots/klondike/. Runs inside
# Dockerfile.visual (visual.yml) but works on any machine with
# godot, cargo and xvfb - output is only byte-stable inside the
# pinned image (llvmpipe + pinned FreeType).
set -eu
cd "$(dirname "$0")/../godot/solitaire_godot3"

# The board scene loads KlondikeCore via the gdnlib - the lib must
# exist before the editor scan and the capture. The pinned
# Dockerfile.visual image has no Rust toolchain: visual.yml builds
# the .so on the runner and stages it into bin/ ahead of `docker
# run`, so without cargo the prebuilt lib is used as-is.
if command -v cargo >/dev/null 2>&1; then
    (cd rust && cargo build --no-default-features)
    cp rust/target/debug/libsolitaire_godot3.so bin/
elif [ ! -f bin/libsolitaire_godot3.so ]; then
    echo "error: no cargo and no prebuilt bin/libsolitaire_godot3.so" >&2
    exit 1
fi

# .import/ is not committed; the editor scan regenerates it (Godot 3
# never exits on its own - timeout kills it, exit 124 is OK).
xvfb-run -a timeout -k 10 120 godot -e --no-window --path . || [ $? -eq 124 ]
[ -n "$(ls -A .import)" ]

xvfb-run -a -s "-screen 0 1480x1000x24" godot \
    --rendering-driver opengl3 --audio-driver Dummy \
    --resolution 1280x800 --path . \
    res://tools/capture_klondike_screenshots.tscn

# The reference phone (Moto G Stylus 5G 2024): touch layout + the
# camera-band / gesture-bar insets the preset bakes in (main.gd):
xvfb-run -a -s "-screen 0 2600x1200x24" \
    env KLONDIKE_SCREENSHOT_SIZE=2400x1080 \
        KLONDIKE_SCREENSHOT_DIR=res://screenshots/phone \
        KLONDIKE_TOUCH_UI=1 \
        KLONDIKE_SAFE_INSETS=105,0,0,60 \
    godot --rendering-driver opengl3 --audio-driver Dummy \
    --resolution 2400x1080 --path . \
    res://tools/capture_klondike_screenshots.tscn

# The Pi 3B GAME HAT panel (480x320, desktop UI - no touch/insets):
xvfb-run -a -s "-screen 0 680x500x24" \
    env KLONDIKE_SCREENSHOT_SIZE=480x320 \
        KLONDIKE_SCREENSHOT_DIR=res://screenshots/gamehat \
    godot --rendering-driver opengl3 --audio-driver Dummy \
    --resolution 480x320 --path . \
    res://tools/capture_klondike_screenshots.tscn
