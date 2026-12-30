#!/bin/sh
# Run the game with a preset or literal window size (layout previews
# on desktop). Sets the env vars main.gd/board.gd read, then execs
# the Godot 3 binary on godot/solitaire_godot3.
#
# Presets:  gamehat = 480x320 (Pi 3B GAME HAT panel)
#           phone = 2400x1080 (20:9 phone, landscape)
#           phone-tall = 2340x1080 (19.5:9 phone, landscape)
#
# Usage:
#   ./scripts/run-at-size.sh gamehat
#   ./scripts/run-at-size.sh phone --touch --insets 0,0,0,32
#   ./scripts/run-at-size.sh 1920x800 -- <extra godot args>
#
# Binary: GODOT3 env var (same convention as test.sh), else the
# first of godot/godot3/godot-3 on PATH.
set -eu

size="${1:?usage: run-at-size.sh <gamehat|phone|phone-tall|WxH> [--touch] [--insets l,t,r,b] [-- <godot args>]}"
shift

case "$size" in
    gamehat)    KLONDIKE_WINDOW=480x320 ;;
    phone)      KLONDIKE_WINDOW=2400x1080 ;;
    phone-tall) KLONDIKE_WINDOW=2340x1080 ;;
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
