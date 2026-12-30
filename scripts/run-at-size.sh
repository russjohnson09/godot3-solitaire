#!/bin/sh
# Run the game with a preset or literal canvas size (layout previews
# on desktop). Each preset renders the device's REAL canvas size and
# lets Godot's screen stretch scale it to the window - the preview's
# layout, fonts included, is exactly what the device shows; only the
# window scale differs. Sets the env vars main.gd/board.gd read,
# then execs the Godot 3 binary on godot/solitaire_godot3.
#
# Presets:  gamehat    - Pi 3B GAME HAT panel: canvas 480x320, 2x
#           phone      - reference phone (Moto G Stylus 5G 2024):
#                        canvas 2400x1080, 0.5x; moto-g-stylus aliases it
#           phone-tall - 19.5:9 phone landscape: canvas 2340x1080, 0.5x
#
# Usage:
#   ./scripts/run-at-size.sh gamehat
#   ./scripts/run-at-size.sh gamehat --scale 3
#   ./scripts/run-at-size.sh phone --touch --insets 0,0,0,32
#   ./scripts/run-at-size.sh moto-g-stylus --touch --insets 60,0,0,60
#       (landscape camera band ~60px left + gesture bar ~60px bottom)
#   ./scripts/run-at-size.sh 1920x800 -- <extra godot args>
#
# Binary: GODOT3 env var (same convention as test.sh), else the
# first of godot/godot3/godot-3 on PATH.
set -eu

size="${1:?usage: run-at-size.sh <gamehat|phone|phone-tall|WxH> [--scale N] [--touch] [--insets l,t,r,b] [-- <godot args>]}"
shift

case "$size" in
    gamehat|phone|moto-g-stylus|phone-tall) KLONDIKE_WINDOW="$size" ;;
    *)
        case "$size" in
            *x*) KLONDIKE_WINDOW="$size" ;;
            *) echo "error: '$size' is not a preset or WxH" >&2; exit 1 ;;
        esac ;;
esac
export KLONDIKE_WINDOW

while [ $# -gt 0 ]; do
    case "$1" in
        --touch) export KLONDIKE_TOUCH_UI=1 ;;
        --scale) shift; export KLONDIKE_SCALE="${1:?--scale needs a number}" ;;
        --scale=*) export KLONDIKE_SCALE="${1#--scale=}" ;;
        --insets) shift; export KLONDIKE_SAFE_INSETS="${1:?--insets needs l,t,r,b}" ;;
        --insets=*) export KLONDIKE_SAFE_INSETS="${1#--insets=}" ;;
        --) shift; break ;;
        *) echo "error: unknown flag '$1'" >&2; exit 1 ;;
    esac
    shift
done

godot="${GODOT3:-}"
if [ -z "$godot" ]; then
    for name in godot godot3 godot-3; do
        if command -v "$name" >/dev/null 2>&1; then
            godot="$name"
            break
        fi
    done
fi
[ -n "$godot" ] || { echo "error: no Godot 3 binary - set GODOT3" >&2; exit 1; }

cd "$(dirname "$0")/.."
# shellcheck disable=SC2086
exec "$godot" --path godot/solitaire_godot3 "$@"
