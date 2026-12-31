# Shared playing-card SVG assets

This directory is the **shared, version-controlled card art set** for
this repo - the Godot project loads the files directly as
`res://assets/cards/<name>.svg` (the editor's importer generates the
usual `.import` sidecars).

- 52 card faces named `{Rank}_of_{Suit}.svg` (e.g. `Ace_of_Spades.svg`,
  `10_of_Hearts.svg`) plus `Back01.svg`-`Back12.svg` card backs.
  Back09/Back10 are more OpenClipart suit-outline backs; Back11/Back12
  are generated locally by `scripts/generate-card-backs.py` (Kenney
  Fish Pack sprites vendored under `back_src/` + procedural art).
- All files are public domain (CC0); provenance and source URLs are
  documented in `rust/klondike/docs/ASSETS_USED.MD`.
- Refresh them with `cargo run --manifest-path rust/klondike/Cargo.toml
  -p klondike_update_cards` (see `rust/klondike/README.MD`). Note that
  Wikimedia rate-limits aggressively these days (429s with long
  `Retry-After` windows, blamed on AI-driven server costs) - pace
  manual downloads and prefer the update tool for bulk fetches.
- The `.import` sidecars pin `svg/scale=0.5` (750x1050 -> 375x525
  rasterization) - a GPU-memory fix for the Raspberry Pi deploy
  target; see
  `docs/technical/deploy_targets/raspberry_pi/GPU_USE.MD`.

## Who uses these

**Godot:** `solitaire_godot3` loads them via
`res://assets/cards/<name>.svg`; `klondike/card.tscn` and the board
scene bind the textures per card.

**Rust:** `klondike_update_cards` re-downloads the set from
`ASSETS_USED.MD`; `klondike_core` names the files via
`Card::svg_filename`. Any new Rust card game should reuse the same
naming so it renders the same art.
