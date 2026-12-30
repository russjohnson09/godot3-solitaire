#!/bin/sh
# Build the solitaire GDNative library and copy it into bin/ (the
# solitaire_godot3.gdnlib points at res://bin/). The crate lives in
# godot/solitaire_godot3/rust and registers KlondikeCore from one init.
#
# Pass --no-default-features via NO_DEFAULT_FEATURES=1 to build against
# the vendored gdnative_api.json (no Godot 3 binary needed at build
# time); the default features regenerate the API JSON from a GODOT3
# binary.
set -eu
cd "$(dirname "$0")"

features=""
if [ "${NO_DEFAULT_FEATURES:-0}" = "1" ]; then
	features="--no-default-features"
fi

mkdir -p bin
(
	cd rust
	cargo build $features
)
if [ -f rust/target/debug/solitaire_godot3.dll ]; then
	cp rust/target/debug/solitaire_godot3.dll bin/solitaire_godot3.dll
elif [ -f rust/target/debug/libsolitaire_godot3.so ]; then
	cp rust/target/debug/libsolitaire_godot3.so bin/libsolitaire_godot3.so
else
	echo "error: no library produced for solitaire_godot3" >&2
	exit 1
fi
echo "GDNative library copied into bin/."
