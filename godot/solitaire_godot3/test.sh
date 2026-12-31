#!/bin/sh
# Run the headless Godot 3 solitaire smoke tests. Requires the
# GDNative DLL/.so in bin/ (./build.sh) and a Godot 3.x binary; point
# GODOT3 at it (default: godot3 on PATH). Import must have run once
# (see import.sh) so the asset .stex/.sample/.fontdata binaries exist.
set -eu
cd "$(dirname "$0")"

if [ ! -d bin ]; then
	echo "bin/ missing - run ./build.sh first" >&2
	exit 1
fi

GODOT3="${GODOT3:-godot3}"
for script in res://tests/test_main_launcher.gd res://tests/test_klondike.gd res://tests/test_klondike_seed.gd res://tests/test_klondike_widgets.gd res://tests/test_sound_players.gd res://tests/test_win_bounce.gd; do
	echo "--- $script ---"
	"$GODOT3" --path . -s "$script" --audio-driver Dummy "$@"
done
