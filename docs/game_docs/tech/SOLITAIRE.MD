# Technical Notes — Solitaire

High-level implementation notes for the collection described in
`docs/game_docs/gdd/SOLITAIRE.MD`.

## Stack

- **Godot 3.6** project at `godot/solitaire_godot3/` (GLES2) —
  GDScript front-ends plus GDNative nodes for each game's rules.
  Godot 3 was chosen over Godot 4 for Raspberry Pi 3 compatibility;
  see `docs/technical/deploy_targets/raspberry_pi/` for the
  3-vs-4 rationale.
- **Rust workspace crates** under `rust/`:
  - `klondike/core` — Klondike rules; its `KlondikeCore` GDNative
    node is `godot/solitaire_godot3/rust/src/klondike.rs`.
  - `klondike/update_cards` — CLI that refreshes the shared card
    SVGs from `rust/klondike/docs/ASSETS_USED.MD`.
  - `rust/vendor/` — patched `gdnative-core`/`gdnative-sys` the
    GDNative crate patches to.

  All GDNative classes are registered by the one
  `godot/solitaire_godot3/rust` crate (module per class, single
  `init` in `src/lib.rs`) into `libsolitaire_godot3.so` /
  `solitaire_godot3.dll`.

## Architecture

One project, one scene tree. `main.tscn`/`main.gd` (the
`run/main_scene`) is a thin launcher that picks the klondike board:
`klondike/board.tscn` on desktop, `klondike/board_android.tscn` on
Android — the variant's root just instances `board.tscn`; the board
script adapts its UI for touch hosts itself. There is no
game-select menu — Klondike is the only game —
and the board's "Menu" button routes back through `main.tscn` to
re-launch the right variant (Android Back quits at the top level).
Each game is wired to its core via
`solitaire_godot3.gdnlib` + `NativeScript` sub-resources; the staged
`.so`/`.dll` libraries live in `bin/` (copied by `./build.sh`).

- **Signal-driven GDNative pattern** — logic nodes are headless:
  they expose board queries and actions as `#[method]`s and emit
  signals (`state_changed`, `game_over`, etc.). Godot scenes render
  the board, handle input, and react to signals — no drawing inside
  Rust.
- **Self-contained game scenes** — each solitaire game ships as one
  `board.tscn` (rules queries, board, top bar, game-over overlay)
  with an `*_android.tscn` variant where needed.
- **Shared assets** — card art comes from the common `assets/cards/`
  SVG set; `ui_theme.tres` provides shared styling; DynamicFont
  resources live under `fonts/`.

## Audio

All SFX are pre-generated WAVs under `assets/audio/`, preloaded
by the `sound_player` scenes so a play call is only `play()` —
nothing is loaded or synthesized on the trigger path. For why
WAV over OGG here (mixer-thread CPU, not start latency) see
`docs/technical/GODOT_AUDIO_OGG_VS_WAV.MD`.

## Testing

- `cargo test --manifest-path rust/<game>/Cargo.toml -p <crate>` for
  each Rust crate, e.g. `rust/klondike/Cargo.toml`; the GDNative
  crate checks with `cargo test -p solitaire_godot3
  --no-default-features --manifest-path
  godot/solitaire_godot3/rust/Cargo.toml`.
- `./test.sh` runs dependency-free `extends SceneTree` checks
  (`tests/test_klondike*.gd`, `tests/test_sound_players.gd`,
  `tests/test_main_launcher.gd`) on a `godot3` binary; Godot 3 has
  no `--headless`, so CI runs them under Xvfb.
- `tools/capture_klondike_screenshots.gd` renders the board at a
  fixed seed and writes PNGs to `screenshots/klondike/`.

## Run

```
(cd godot/solitaire_godot3 && ./build.sh && ./import.sh)
godot3 --path godot/solitaire_godot3
```
