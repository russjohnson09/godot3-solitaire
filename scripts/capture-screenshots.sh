#!/bin/sh
# Recapture the deterministic Klondike screenshots for all three
# targets. This is THE script agents run after any UI change
# (AGENTS.md); it runs inside Dockerfile.visual in CI (visual.yml)
# and via scripts/capture-screenshots-docker.sh on a dev machine.
#
#   ./capture-screenshots.sh         baseline dirs: screenshots/
#                                    {klondike,phone,gamehat}/
#                                    (committed; only meaningful
#                                    inside the pinned image)
#   ./capture-screenshots.sh --local disposable previews under
#      [phone|klondike|gamehat]      screenshots/local/ (gitignored)
#                                    - for eyeballing a layout or
#                                    letting an AI read the PNGs.
#                                    A native host's GPU/FreeType
#                                    output is NOT byte-stable, so
#                                    never commit local output.
#
# UI-change workflow (AGENTS.md): check the change locally on the
# phone pass first - it is the most layout-sensitive target - then
# confirm all targets through scripts/capture-screenshots-docker.sh.
set -eu
cd "$(dirname "$0")/../godot/solitaire_godot3"

LOCAL=0
TARGETS="klondike phone gamehat"
if [ "${1:-}" = "--local" ]; then
    LOCAL=1
    [ -n "${2:-}" ] && TARGETS="$2"
fi
BASE=res://screenshots
[ "$LOCAL" = "1" ] && BASE=res://screenshots/local

# Fixed watermark stamps for captures: version.txt/release_date.txt
# are generated at export time (untracked, "dev" locally), so without
# these the baseline diff breaks whenever a real build's stamps leak
# into a capture - or renders a different string per machine.
echo "1.0.0" > version.txt
echo "2027-01-01" > release_date.txt

# The board scene loads KlondikeCore via the gdnlib - the lib must
# exist before the editor scan and the capture. The pinned
# Dockerfile.visual image has no Rust toolchain: visual.yml builds
# the .so on the runner and stages it into bin/ ahead of `docker
# run`, so without cargo the prebuilt lib is used as-is. build.sh
# stages the right artifact for the host (dll or so).
if command -v cargo >/dev/null 2>&1; then
    NO_DEFAULT_FEATURES=1 sh ./build.sh
elif [ ! -f bin/libsolitaire_godot3.so ] && [ ! -f bin/solitaire_godot3.dll ]; then
    echo "error: no cargo and no prebuilt lib in bin/" >&2
    exit 1
fi

# xvfb only exists where it's needed (Linux/container); on Windows
# the window presents natively. Godot 3 never exits the editor scan
# on its own - timeout kills it, exit 124 is OK.
HAS_XVFB=0
command -v xvfb-run >/dev/null 2>&1 && HAS_XVFB=1

# llvmpipe tiles rasterization across threads and a few edge pixels
# can land differently run-to-run; single-threaded rendering is
# byte-stable, which is what the baseline diff requires.
export LP_NUM_THREADS=1

# run_capture <xvfb screen WxHxD> <env assignments...>
run_capture() {
    screen="$1"; shift
    if [ "$HAS_XVFB" = "1" ]; then
        xvfb-run -a -s "-screen 0 $screen" env "$@"
    else
        env "$@"
    fi
}

# The editor scan regenerates the .import/ cache - needed on a cold
# checkout or after adding assets, minutes on a slow host. Skip it
# when the cache is already populated (CAPTURE_RESCAN=1 forces it,
# e.g. after adding a new asset that imports wrong).
if [ -z "$(ls -A .import 2>/dev/null)" ] || [ "${CAPTURE_RESCAN:-}" = "1" ]; then
    if [ "$HAS_XVFB" = "1" ]; then
        xvfb-run -a timeout -k 10 120 godot -e --no-window --path . || [ $? -eq 124 ]
    else
        timeout -k 10 120 godot -e --no-window --path . || [ $? -eq 124 ]
    fi
    [ -n "$(ls -A .import)" ]
fi

# Do NOT pass --rendering-driver: the Windows build is GLES2-only and
# a mismatched driver flag silently demotes the positional scene arg
# to a plain run (the main scene opens and the capture never runs).
# project.godot pins GLES2 anyway.

# Desktop baseline (1280x800):
case " $TARGETS " in *" klondike "*)
    run_capture "1480x1000x24" \
        KLONDIKE_SCREENSHOT_SIZE=1280x800 \
        KLONDIKE_SCREENSHOT_DIR=$BASE/klondike \
        godot --audio-driver Dummy --resolution 1280x800 --path . \
        tools/capture_klondike_screenshots.tscn ;;
esac

# The reference phone (Moto G Stylus 5G 2024): touch layout + the
# camera-band / gesture-bar insets the preset bakes in (main.gd):
case " $TARGETS " in *" phone "*)
    run_capture "2600x1200x24" \
        KLONDIKE_SCREENSHOT_SIZE=2400x1080 \
        KLONDIKE_SCREENSHOT_DIR=$BASE/phone \
        KLONDIKE_TOUCH_UI=1 \
        KLONDIKE_SAFE_INSETS=105,0,0,60 \
        godot --audio-driver Dummy --resolution 2400x1080 --path . \
        tools/capture_klondike_screenshots.tscn ;;
esac

# The Pi 3B GAME HAT panel (480x320, desktop UI - no touch/insets):
case " $TARGETS " in *" gamehat "*)
    run_capture "680x500x24" \
        KLONDIKE_SCREENSHOT_SIZE=480x320 \
        KLONDIKE_SCREENSHOT_DIR=$BASE/gamehat \
        godot --audio-driver Dummy --resolution 480x320 --path . \
        tools/capture_klondike_screenshots.tscn ;;
esac

echo "captured under $(echo "$BASE" | sed 's|res://|godot/solitaire_godot3/|')/"
