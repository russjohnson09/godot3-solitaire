#!/bin/sh
# Regenerate every app icon from the Back01 card art:
#
#   1. Godot rasterizes assets/icons/app_icon_card.svg to PNG at the
#      resolution its .import pins (svg/scale=4 -> 560x760). The
#      .import/ cache must exist (./import.sh once, or the scan in
#      capture-screenshots.sh).
#   2. Python (Pillow) composites the icon family:
#      master tile, launcher/adaptive icons, project icon.
#   3. rust/tools png-to-ico packs the Windows .ico.
#
#   ./scripts/generate-app-icon.sh [godot-binary]
set -eu
cd "$(dirname "$0")/.."
GODOT="${1:-${GODOT3:-godot3}}"

"$GODOT" --path godot/solitaire_godot3 -s res://tools/svg_to_png.gd \
    --audio-driver Dummy -- \
    res://assets/icons/app_icon_card.svg res://assets/icons/app_icon_card.png
python scripts/generate-app-icon.py
cargo run --quiet --manifest-path rust/tools/Cargo.toml --bin png-to-ico -- \
    godot/solitaire_godot3/assets/icons/app_icon_512.png \
    godot/solitaire_godot3/assets/icons/app_icon.ico
