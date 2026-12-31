# AGENTS.md

You are an agent working in this repository. This file holds general
guidance for tasks across the codebase.

This repo was split out of `godot-tetris`: the offline solitaire
features (currently Klondike only) live here. The same conventions
apply - when porting more solitaire games over, keep the structure
below.

## Repository structure

- **`docs/`** - design documents and reference pages:
  `KLONDIKE_SOLITAIRE_RULES.MD` (game rules), `SOLITAIRE.MD` (family
  status), `RUST_STYLE_GUIDE.MD`, `game_docs/` (GDD + tech doc pairs
  and drawio mockups - see `game_docs/AGENTS.MD`), `technical/`
  (quality, clippy.toml, audio format rationale, Pi deploy targets),
  `assets/used/` (asset provenance).
- **`rust/`** - Rust workspaces. Every project is its own workspace
  rooted at `rust/<game_name>/Cargo.toml`:
  ```
  rust/<game_name>/
    Cargo.toml          # [workspace] root
    core/         # game logic / state (rules, events)
    update_cards/ # card-art refresh CLI (klondike only, for now)
  ```
  `rust/vendor/` holds patched `gdnative-core`/`gdnative-sys` copies -
  see `rust/vendor/README.md` for the three patches (null-args fix,
  bindgen opaque-struct workaround, `native_call_cb` allowlist). The
  GDNative crate must patch to these, not to crates.io.
  `rust/tools/` is a Rust project for repo tooling - binaries under
  `src/bin/` (e.g. `create-release-keystore`). Non-trivial tooling
  defaults to Rust (no Python - the point of the rule is to keep
  larger scripts out of it): implement it here, and let
  `scripts/*.sh` be nothing more than thin wrappers that `cargo run`
  the tool. Genuinely simple scripts (env setup, a preset map, an
  exec) may be plain shell in `scripts/` - if one grows logic worth
  a test, move it to `rust/tools/`.
- **`godot/`** - Godot 3.6 (GLES2) projects. `solitaire_godot3` is the
  Klondike project: scenes under `klondike/`, shared assets under
  `assets/`, and its GDNative crate under `godot/solitaire_godot3/rust/`.

### Core vs Front-end pattern

Every game follows a `core` + front-end split:

- A **display-independent Rust core** (`core/`) owns rules, state, and
  event handling.
- A **front-end** is a **Godot 3 GDNative** node
  (`godot/solitaire_godot3/rust` module, e.g. `KlondikeCore`).

Run tests/cargo checks from the **repository root**, using the
workspace root manifest for the crate's project:

```bash
cargo test --manifest-path rust/<project>/Cargo.toml --workspace
# or for a single crate:
cargo test --manifest-path rust/<project>/Cargo.toml -p <crate>
```

## Quality attributes for new code

When designing, reviewing, or adding features, name the quality
attributes that matter (maintainability, testability, determinism,
debuggability, etc.) and write checkable acceptance criteria for them.
Put rules/logic in the display-independent `core/` crates, keep logic
deterministic (seeded RNG, no wall-clock/global state), and attach a
test or explicit manual check to each criterion. See
`docs/technical/quality/QUALITY_ATTRIBUTES.MD` for guidance based on the
arc42 quality model (quality characteristics, requirements format, and
solution approaches), and
`docs/technical/quality/AI_GENERATED_CODE.MD` for how these qualities
apply to AI-generated code.

## Common workflow steps

1. Locate the relevant crate: `rust/<name>/Cargo.toml`.
2. Read its source and type definitions before editing.
3. Make minimal, idiomatic changes; preserve public signatures and
   error types unless asked otherwise.
4. Propagate errors with `Result` and `?`; avoid `.unwrap()` or
   `unsafe` outside tests unless requested.
5. Do not add new dependencies to `Cargo.toml` unless explicitly
   requested.
6. Verify edits with targeted checks (`cargo check --tests`,
   `cargo test <test_name>`, and `cargo clippy --all-targets --
   -D warnings` for lint cleanliness).
7. Fix root causes of compiler errors; do not silence warnings with
   `#[allow(...)]`.

### Clippy lints

- Each workspace root declares `[workspace.lints]` (`unsafe_code`,
  `clippy::all`, `unwrap_used`, `expect_used`, `panic`); member crates
  opt in via `[lints] workspace = true` or declare stricter per-crate
  `[lints.clippy]` denies (klondike does the latter, including in
  tests - see `rust/klondike/clippy.toml`).

## Readability

This repo prioritizes code a human can read top-to-bottom without
decoding. When two versions are both correct, choose the clearer one -
not the shorter or cleverer one. Applies to every language in the repo
(Rust, GDScript, shell, docs-adjacent tooling).

- **Names carry meaning.** Prefer `cells_cleared_this_frame` over `n`;
  spell out abbreviations in public APIs and use domain terms in
  locals. A reader should not have to expand a name mentally.
- **Small, single-purpose functions.** If a function needs a comment
  to explain its control flow, split it or rename it. Keep nesting
  shallow - prefer early returns over deep `if`/`else` pyramids.
- **Explicit over implicit.** Avoid dense one-liners, nested
  ternaries, chained pipelines that hide the data flow, and magic
  numbers (name them constants). The straightforward version is the
  right version.
- **Comments explain *why*, not *what*.** Don't narrate the code.
  Reserve comments for non-obvious invariants, domain rules,
  workarounds, and surprising behavior; delete comments that just
  restate the line.
- **Match the file you're in.** Follow the surrounding naming,
  structure, and idioms. Don't introduce a new pattern in one file
  when the codebase already has an established one.
- **ASCII only** in code and documentation - no unicode punctuation
  (`->` not an arrow char, `x` not a multiplication sign, `-` not an
  em/en dash). Convert rather than sprinkle unicode when editing.
- **Don't be clever for its own sake.** No golfed code, no
  abbreviations for brevity, no "optimization" that obscures intent.
  Fast enough and readable beats fast.
- **Docs track the code.** When you change behavior, update the
  relevant doc comments/docs in the same edit - stale docs are worse
  than none.

## Rebuilding Godot extensions

Every Godot project in this repo is Godot 3.6 with GDNative. The
`.gdnlib` loads the cdylib out of the project's `bin/` dir
(`godot/solitaire_godot3/bin/libsolitaire_godot3.so`), staged there
from the crate's `target/` output - so `cargo check`/`clippy`/`test`
do **not** update what the editor runs. After any change that can
affect the GDNative crate - the `solitaire_godot3` crate itself *or*
a dependency it links (`klondike_core`) - finish by rebuilding and
restaging:

```bash
(cd godot/solitaire_godot3 && ./build.sh)
# or by hand:
(cd godot/solitaire_godot3/rust && cargo build) && \
  cp godot/solitaire_godot3/rust/target/debug/libsolitaire_godot3.so \
     godot/solitaire_godot3/bin/
```

Build with `--no-default-features` (or `NO_DEFAULT_FEATURES=1` for
build.sh) when no Godot 3 binary is on PATH - it builds against the
vendored `gdnative_api.json` instead of regenerating it from
`GODOT3`. Do this every time, not just when asked.

Other targets stage under `bin/` too (see the `.gdnlib` entries):
`./build.sh --android` cross-compiles for arm64-v8a + armeabi-v7a
into `bin/android/<abi>/` (needs the Android NDK); a host build on
32-bit ARM (`armv6l`/`armv7l`/`armhf`, e.g. a Pi OS 32-bit install)
stages into `bin/arm32/` so it can't clobber the 64-bit `.so`.

**Assume extensions are already built.** When testing or editing
`godot/solitaire_godot3`, treat the GDNative `.so`/`.dll` under `bin/`
as present. Not every environment pre-builds them - so if the `bin/`
library is missing, build it with the commands above before running
the smoke tests or the editor.

## Godot 3 GDNative crate (`godot/solitaire_godot3/rust/`)

All Godot work in this repo is Godot 3 (GDNative, GLES2 - chosen for
the Raspberry Pi 3B in godot-tetris). The game cores live in one
crate at `godot/solitaire_godot3/rust/` (`gdnative = "0.11.3"`, own
workspace + `[patch.crates-io]` to `rust/vendor/`): one module per
game (`klondike.rs`; spider/golf/tripeaks can join as they are
ported), all registered by a single `init` in `src/lib.rs` into one
`libsolitaire_godot3.so`/`solitaire_godot3.dll`.

- `build.sh` runs `cargo build` and copies the `.so` into `bin/`.
  The default `custom-godot` feature regenerates the GDNative API
  JSON at build time and needs `GODOT_BIN` (or `GODOT3`) pointing at
  a Godot 3.x binary; `cargo build --no-default-features` builds
  against the vendored `gdnative_api.json` instead (what
  `rust-checks.yml` uses - no Godot 3 binary in CI).
- The `.gdnlib` needs `Server.64=` in addition to `X11.64=` - the
  Linux headless binary reports platform "Server".

## Godot 3 solitaire project (`godot/solitaire_godot3/`)

- **Extension wiring**: the klondike scene references its core via
  `solitaire_godot3.gdnlib` + a `NativeScript` sub-resource naming
  the class (`KlondikeCore`); the DLL/.so lives in `bin/`
  (`./build.sh` copies it from the `rust/` workspace; Android ABIs
  go under `bin/android/`, 32-bit ARM under `bin/arm32/`).
- **Entry point**: `main.tscn`/`main.gd` is a thin launcher that
  hands off to `klondike/board.tscn` on every target - one board
  scene for all of them; touch UI/safe area adapt in board.gd via
  `_is_touch_ui()`/`_apply_safe_area()`. The board's "Menu" button
  and Esc-exit route back through it, while Android Back quits at
  the top level. There is no game-select menu - Klondike is the
  only game, and Android is the primary deploy target (see
  `docs/technical/deploy_targets/`).
- **Screen-size previews**: `scripts/run-at-size.sh <gamehat|phone|
  phone-tall|WxH> [--scale N] [--touch] [--insets l,t,r,b]` launches
  the game at a preset size - it sets `KLONDIKE_WINDOW`/`KLONDIKE_SCALE`
  (read in `main.gd`; presets render the device's real canvas,
  viewport-stretched), `KLONDIKE_TOUCH_UI` and `KLONDIKE_SAFE_INSETS`
  (board.gd).
- **Fonts**: Godot 3 has no `font_size` theme item - sizes live in
  `DynamicFont` resources under `fonts/` (`lato_regular_*`,
  `lato_bold_*`, `imfell_*` per size), referenced by the theme and
  scene `custom_fonts/font` overrides. Scripts build a `DynamicFont`
  at runtime for touch-scaled text.
- **Assets**: `.import` sidecars **are** committed (they carry the
  per-asset import settings); only the `.import/` cache dir (the
  `.stex`/`.sample`/`.fontdata` binaries) is gitignored and
  regenerated on first open (`./import.sh`, or `--editor --quit`
  under xvfb). Exception: `screenshots/` carries a `.gdignore`, so
  the editor never imports it - captured PNGs are the visual-diff
  baselines, not game assets (also keeps them out of exports).
- **Verification**: `./test.sh` runs the `tests/test_klondike*.gd`,
  `tests/test_main_launcher.gd` and `tests/test_sound_players.gd`
  headless scripts. PRs also run `.github/workflows/build.yml`:
  these tests under xvfb plus a real export of every preset
  (artifacts uploaded as `exports`).
- **Versioning + releases**: git tags are the single version
  source of truth - `release.yml` on merge to main takes the
  latest remote `v*` tag, bumps the patch, exports all presets and
  publishes a tagged GitHub release with them (every merge
  releases; a real failure still fails). `version.txt` and
  `release_date.txt` are **generated at export time**, never
  committed - `export-all.yml` stamps them into the checkout so the
  APK `version/name`+`version/code` and board.gd's bottom-left
  watermark agree with the tag; local runs show `dev`. To raise
  the floor (e.g. a `1.1.0` milestone) push a `v*` tag by hand.
  The actual export job lives in reusable `export-all.yml`, shared
  by `build.yml` (PRs) and `release.yml` (main).
- **Screenshots**: `tools/capture_klondike_screenshots.tscn` renders
  the board through seven seeded states (new game, settings open,
  card-back picker, settings scrolled to the bottom, in-progress,
  auto-check offered, game-over; fixed
  `KLONDIKE_SCREENSHOT_SEED`, default 1). The overlay/popup
  structure and per-state gallery live in
  `docs/technical/UI_LAYOUT.MD`; full capture details - including
  why a real display is required (Godot 3's headless mode does not
  render) and platform gotchas - live in
  `docs/technical/SCREENSHOT_CAPTURE.MD`.
- **Two ways to capture.** `scripts/capture-screenshots.sh --local`
  runs natively and writes disposable previews to
  `screenshots/local/` (gitignored) - the fast loop for eyeballing a
  layout or letting an AI agent read the PNGs to check a menu is
  formatted properly. It is NOT byte-stable, so never commit its
  output. `scripts/capture-screenshots-docker.sh` is the
  CI-equivalent: it captures inside the pinned `Dockerfile.visual`
  image (GHCR pull or local build) into the committed baseline dirs -
  see `docs/technical/GHCR_VISUAL_IMAGE.MD`.
- **UI-change workflow**: iterate locally on the phone pass first -
  `scripts/capture-screenshots.sh --local phone` - since the touch
  layout + safe-area insets are where formatting breaks. Once the
  phone shots look right, confirm all targets with
  `scripts/capture-screenshots-docker.sh` and commit the result.
- **Docs**: `scripts/check-doc-links.sh` verifies every relative
  link and image ref in `docs/**` resolves to a real file - run it
  before pushing changes to docs or files they link to (e.g.
  `screenshots/`). The `docs.yml` workflow gates PRs on it.
- **CI gates**: `main` is a protected branch - PRs need the checks
  listed in `docs/technical/CI_CHECKS.MD`. Never path-filter a
  workflow that produces a required check (a check that never runs
  blocks the merge).
- **UI changes update screenshots.** Any change that alters the
  board's look (layout, themes, fonts, textures, watermarks) must
  regenerate the committed baselines in the same change: run
  `scripts/capture-screenshots-docker.sh` (or the `update-snapshots`
  workflow_dispatch on `visual.yml`) and commit the diff. Never
  leave stale baselines: the visual-diff check on PRs compares
  against them.

## Testing Godot projects

Godot 3 has no `--headless` or `--import` flag: headless runs use
`xvfb-run`, and the `--editor --quit` scan is what regenerates the
`.import/` cache (`godot/solitaire_godot3/import.sh` wraps it).
House style is dependency-free checks: a script that `extends
SceneTree`, run with `godot3 -s`, exiting 0/1 for CI gating.

```bash
# One-time (regenerates .import/ cache):
xvfb-run -a godot3 --editor --quit --path godot/solitaire_godot3
# Then run the test script(s):
xvfb-run -a godot3 --path godot/solitaire_godot3 -s res://tests/test_<name>.gd --audio-driver Dummy
```

Conventions for new tests:

- Put them in `tests/` inside the project; name `test_*.gd`.
- Drive checks through the real scene
  (`load("res://klondike/board.tscn").instance()`) where practical,
  and unit-test pure logic classes directly.
- Print `ok -`/`FAIL -` per check and `quit(0)`/`quit(1)` at the end
  so the exit code is meaningful.
- Keep tests headless-safe: no rendering assumptions, no real audio
  device (the Dummy audio driver is fine), and guard calls that can
  return `nan` under xvfb (`OS.get_screen_refresh_rate()`).

### GDScript conventions

- Do **not** use `:=` type inference in `.gd` files. It is a parse
  error ("Cannot infer the type of ...") whenever the right-hand side
  is a `Variant` - which is what every GDNative `#[method]` returns,
  so any call into a Rust extension node breaks the script. Use an
  explicit type (`var count: int = core.tableau_len(pile)`) or a
  plain untyped `var x = ...` (Variant) instead.
- Do **not** construct engine objects ad hoc with
  `TextureRect.new()`, `Label.new()`, `ColorRect.new()`, etc. in game
  code. Put the node in a `.tscn` scene and instance it with
  `preload("res://...").instance()` instead, so styling, exported
  properties and child layout live in the scene where they can be
  edited in the inspector. `klondike/card.tscn` (one card face) is
  the pattern to follow; plain `new()` is only acceptable for trivial
  one-off helpers like invisible click-catcher rects.
- This is Godot **3.x** - do not use Godot 4 API names (e.g. Control
  position is `rect_position`, not `.position`; `custom_minimum_size`
  is `rect_min_size`). Wrong names fail silently on `.tscn`
  properties and as script errors on method calls, so verify against
  the engine's own class reference: `godot --doctool <out_dir>`
  dumps the full 3.6 class docs as XML.
- **Custom-drawn boards/canvases must be `tool`.** Any `.gd` that
  renders via `_draw()` gets `tool` on line 1 so the scene previews
  in the editor instead of showing an empty rect. The script must
  then handle "no bound core" (`Engine.editor_hint` / `core ==
  null`): draw a static preview position from hardcoded data - never
  call into a GDNative node that isn't there - and keep all input
  inert in the editor.

## Asset provenance docs (required)

Third-party art/audio must keep provenance next to the files: the
`README.md` files under `godot/solitaire_godot3/assets/` name the
source and licence for each asset set, and
`rust/klondike/docs/ASSETS_USED.MD` is the file/URL table
`klondike_update_cards` re-downloads from. Keep both current when
adding or replacing assets.

`ASSETS_USED.MD` is machine-parsed: **every `| \`name.svg\` |` table
row must carry an http(s) URL in the second column**, or
`parse_assets_used` errors. Generated/non-downloadable art goes in
bullets or prose, not a table row. After editing the file, run
`cargo test --manifest-path rust/klondike/Cargo.toml -p
klondike_update_cards` - `real_asset_table_lists_every_deck_card`
verifies the doc still parses and lists the full deck.

## TODO items

Deferred work lives in `TODO.md` at the repo root. Three rules for
every item:

- **Record the original prompt** - quote the user's request
  verbatim in a `> Prompt:` line under the item's heading. The
  prompt is the intent and the acceptance criteria; context notes
  can come after it.
- **Commit the addition immediately** - on whatever branch the
  work was discussed, not bundled into a later change.
- **Remove the item when complete** - delete the section in the
  commit that finishes the work; nothing gets checked off and left
  behind.

The header comment in `TODO.md` shows the item format.

## Branching

`main` is the default branch and must not be committed or pushed to
directly - all work goes through feature branches and PRs, with
**squash merges only** into `main`. If the
working tree is on `main`, check out a new branch before committing;
if it is already on a feature branch, keep using it rather than
creating a new one. Commit and push often - just never directly on
`main`.

## Commits

Match the existing history style: short imperative subject lines.
Do not commit generated artifacts (`target/`, `.import/`, `bin/*.so`).
`export_presets.cfg` is committed - its `keystore/*` fields must stay
empty; never commit Android signing credentials.

Commits made by Devin must use a per-commit identity so they are
distinguishable from the human maintainer's commits. Do **not** set
`user.name`/`user.email` in git config (global or local). Instead pass
the identity on the commit command itself:

```bash
git -c user.name="Devin" -c user.email="devin@cognition.ai" commit ...
```

Keep the `Co-Authored-By: Devin` trailer in the commit message as an
additional marker.

## Logs

Long-running or streamed command output (CI watches like
`gh run watch`, builds, test suites) should be redirected to a file
under `logs/` at the repo root so the user can tail it in their
editor while it runs. `logs/` is gitignored - it exists for
visibility only; never commit its contents.
