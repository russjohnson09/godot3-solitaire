#!/bin/sh
# Print a URL as a scannable QR code in the terminal - pair with
# `python -m http.server` to pull a file onto a phone over the LAN:
#
#   (cd godot/solitaire_godot3/dist && python -m http.server 8000) &
#   ./scripts/qr-link.sh "http://$(hostname -I | awk '{print $1}'):8000/klondike-debug.apk"
set -eu
cd "$(dirname "$0")/.."
exec cargo run --quiet --manifest-path rust/tools/Cargo.toml \
    --bin qr-link -- "$@"
