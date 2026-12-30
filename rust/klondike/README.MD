# Klondike Solitaire

Klondike Solitaire built as a small Rust workspace plus a Godot 3
front-end. The rules state lives in a display-independent core crate
(`klondike_core`); the Godot project at `godot/solitaire_godot3`
renders that state and translates clicks/keys into core API calls
through the `KlondikeCore` GDNative node.

Rules follow `docs/KLONDIKE_SOLITAIRE_RULES.MD` at the repository root:
seven tableau piles, four Ace->King foundations, stock/waste with
draw-1 or draw-3, optional pass limits, optional foundation retreat,
and win/loss detection.

## Layout

```
rust/klondike/
+--- Cargo.toml        workspace (core + update_cards)
+--- core/             klondike_core - game logic
|   +--- src/card.rs       Card, Suit (rank 1-13, face_up, svg_filename)
|   +--- src/shuffle.rs    ordered deck + seeded SplitMix64 shuffle
|   +--- src/game.rs       KlondikeGame, GameConfig, Source, move rules, undo
|   +--- src/ai.rs         Autoplay - simple greedy autoplay AI (see below)
|   +--- src/solver.rs     solver API: deterministic result for a deal
|   +--- src/seeds.rs      rate_seed/SeedRating - score deals by autoplay result (see below)
|   +--- src/bin/find_easy_seeds.rs  CLI that scans a seed range for easy deals
|   +--- src/fun_facts.rs  FUN_FACTS + seeded random_fun_fact pick for the startup fact
|   +--- tests/game_tests.rs   29 integration tests over hand-built positions
|   +--- tests/autoplay_tests.rs  14 tests: wins, reveals, cycle detection, determinism
|   +--- tests/solver_tests.rs  4 tests: solver results on dealt/canned positions
|   +--- tests/seed_rating_tests.rs  2 tests: rating score invariant, known-winnable seed
|   +--- tests/fun_fact_tests.rs  3 tests: fact list hygiene, seeded-pick determinism/variety
+--- update_cards/     klondike_update_cards - CLI that refreshes godot/solitaire_godot3/assets/cards/ (binary: klondike_update_cards)
    +--- src/main.rs       parses docs/ASSETS_USED.MD, downloads one SVG every 5 s by default, honours 429 Retry-After
    +--- tests/cli_tests.rs    local-TCP-server tests: pacing, 429 retry, non-SVG rejection, dry-run
```

## Build and test

```bash
# Rust workspace (core + update_cards):
cargo test --manifest-path rust/klondike/Cargo.toml --workspace

# Godot 3 front-end (GDNative library into bin/, then smoke tests):
(cd godot/solitaire_godot3 && ./build.sh && ./test.sh)
```

## Updating the card SVGs

The `klondike_update_cards` binary refreshes the 52 SVGs in
`godot/solitaire_godot3/assets/cards/`. It parses the file/URL table in
`docs/ASSETS_USED.MD` (so that table stays the single source of truth
for where each card comes from) and re-downloads every card from
there:

```bash
cargo run --manifest-path rust/klondike/Cargo.toml -p klondike_update_cards
```

Run it from the repository root like the other commands; the default
asset paths are resolved from the crate location, not the current
directory. Useful options (`--help` for the full list):

| Option | Effect |
|--------|--------|
| `--dry-run` | Print what would be downloaded; touch nothing. |
| `--missing-only` | Skip cards whose SVG already exists and is non-empty - use this to resume an interrupted run. |
| `--only <name>` | Update just one card (repeatable/comma-separated, `.svg` optional), e.g. `--only Ace_of_Spades`. |
| `--delay-secs <f>` | Minimum seconds between downloads (default: **5**, so a full refresh takes at least ~41/4 minutes). |
| `--max-retries <n>` | Retries per card after the first attempt (default: 5). |
| `--timeout-secs <f>` | Per-request timeout (default: 30). |
| `--assets-dir <path>`, `--assets-used <path>` | Override the cards directory / asset table. |

Rate limiting is respected rather than fought: downloads are paced to
one card every 5 seconds by default, and an HTTP 429 response waits
out the server's `Retry-After` header (delta-seconds or HTTP-date;
Wikimedia has asked for 600 s) before retrying the same card. Wikimedia
currently rate-limits aggressively - reportedly because AI-driven
traffic has raised their server costs - so even modest bursts can earn
a long cooldown; keep `--delay-secs` at 5 or higher for bulk fetches. Without
a `Retry-After`, 429s back off exponentially from 30 s (capped at
600 s; 5xx/network errors back off from the pacing delay, capped at
60 s). If a card still returns 429 after its retries, the run aborts
with a non-zero exit instead of hammering the remaining cards - rerun
with `--missing-only` once the limit lifts. Responses are validated
as SVGs and written atomically (temp file + rename), so an error page
or a dropped connection never clobbers a good card. Exit status is
0 when every selected card is up to date, 1 if any download failed,
and 2 for argument/setup errors.
