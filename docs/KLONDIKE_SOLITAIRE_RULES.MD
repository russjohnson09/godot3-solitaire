# Klondike Solitaire Rules

This document describes how the Klondike Solitaire game is played and how this repository's implementation (`rust/klondike`) models them.

## 1. The Game in Brief

Klondike is the classic "Solitaire" card game. The goal is to move all cards to four foundation piles, built from Ace to King by suit.

## 2. Layout

### Tableau (7 columns)

The 52-card deck is shuffled and dealt pile by pile: column *n*
receives *n + 1* cards, so the leftmost column has one card and the
rightmost has seven (28 tableau cards total, leaving 24 in the stock).
Within each column all dealt cards are face-down except the top card,
which is face-up; deeper cards flip over as they are exposed.

### Foundations (4 piles)

- One per suit: ♠ ♡ ♢ ♣
- Built Ace -> King by suit (A, 2, 3, ..., K)

### Stock & Waste

- **Stock:** Remaining cards after tableau setup.
- **Waste:** Cards drawn from stock, one or three at a time (configurable via `GameConfig`).
- Unlimited passes through the stock are typically allowed unless a limit is configured.

### Reserved Cells (optional)

- Some variants allow 1-4 reserve cells for single-card storage. This repository's implementation does not use reserve cells.

## 3. Moves

### From Tableau to Foundation

- Move a valid run (King down to Ace by suit) from tableau to the matching foundation pile.

### Within Tableau

- Move a run of face-up cards from one tableau column to another.
- The run's bottom card must be one rank lower than the destination's top card, and colors must alternate (red/black).
- Only the top face-up card of a column may be moved, or a valid run starting from it.

### From Stock to Tableau/Face

- Draw from stock (1 or 3 cards depending on `GameConfig`).
- Top waste card may be moved to tableau or foundation.

### King to Empty Column

- Any King (or valid run starting with a King) may be placed in an empty tableau column.

### From Foundation to Tableau

- A foundation's top card may move back onto the tableau ("foundation retreat"), subject to the usual tableau placement rules. This is a per-front-end option - `GameConfig::allow_foundation_retreat` - off in the core's default config but enabled by the Godot 3 board (`solitaire_godot3`'s klondike module).

## 4. Win Condition

- All 52 cards have been moved to the four foundation piles, each built Ace->King by suit.

## 5. How This Repository Implements It

- `klondike_core` crate holds all rules: `KlondikeGame`, `GameConfig`, `Source`, move rules, and undo (`KlondikeGame::undo`).
- The Godot 3 front-end (`godot/solitaire_godot3`, `klondike/board.tscn`) translates clicks into core API calls through the `KlondikeCore` GDNative node: click a card to pick it up, click a destination pile to drop it, click the stock to draw. Toolbar buttons provide new game, undo, seed entry, and settings.
- AI: a simple greedy autoplay AI lives in `klondike_core/src/ai.rs`, and `src/solver.rs` + `src/seeds.rs` rate deals by autoplay result (`src/bin/find_easy_seeds.rs` scans a seed range for easy deals - see `EASY_SEEDS.MD`).
- Shuffle: `SplitMix64` seeded shuffle for new games.
- 29 integration tests over hand-built positions (`tests/game_tests.rs`), 14 autoplay tests, 4 solver tests, 2 seed-rating tests, and 3 fun-fact tests.

## 6. Sources

- Rules based on standard Klondike / Solitaire rules (see Wikipedia "Klondike" for full details).
- Bicycle Cards official rules reference.

## 7. Refreshing Card Assets

To update the card SVGs (which live in `godot/solitaire_godot3/assets/cards/`):

```bash
cargo run --manifest-path rust/klondike/Cargo.toml -p klondike_update_cards
```

This binary parses `rust/klondike/docs/ASSETS_USED.MD`, downloads one SVG every 5 seconds (honoring HTTP 429 Retry-After), and writes the files.
