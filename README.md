# godot3-solitaire

Offline solitaire games split out of `godot-tetris` — currently
Klondike Solitaire only. No online features.

## Layout

- **`rust/klondike/`** — `klondike_core` (rules/state, no UI deps) plus
  `klondike_update_cards` (card-art refresh CLI). See
  [`rust/klondike/README.MD`](rust/klondike/README.MD).
- **`rust/vendor/`** — patched `gdnative-core`/`gdnative-sys` copies the
  GDNative crate patches to (see `rust/vendor/README.md`).
- **`godot/solitaire_godot3/`** — Godot 3.6 (GLES2) project: the
  Klondike scenes under `klondike/`, shared card/audio/font assets, and
  the `solitaire_godot3` GDNative crate under `rust/` that registers
  `KlondikeCore`.
- **`docs/`** — rules and design notes: `KLONDIKE_SOLITAIRE_RULES.MD`,
  `SOLITAIRE.MD` (variant status), `game_docs/` (GDD + tech doc pairs),
  `technical/` (quality, clippy, audio, Pi deploy targets),
  `RUST_STYLE_GUIDE.MD`, `assets/used/` (asset provenance).

## Build and test

```bash
# Rust tests + lints:
cargo test --manifest-path rust/klondike/Cargo.toml --workspace

# GDNative library -> bin/ (NO_DEFAULT_FEATURES=1 builds against the
# vendored gdnative_api.json when no Godot 3 binary is on PATH):
(cd godot/solitaire_godot3 && ./build.sh)

# Headless smoke tests (needs a Godot 3.x binary, xvfb-run on CI):
(cd godot/solitaire_godot3 && ./test.sh)

# Regenerate the committed screenshots (windowed run, not headless):
godot3 --path godot/solitaire_godot3 --audio-driver Dummy \
  --resolution 1280x800 res://tools/capture_klondike_screenshots.tscn
# writes godot/solitaire_godot3/screenshots/klondike/*.png
```
