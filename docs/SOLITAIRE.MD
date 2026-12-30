# Solitaire — Variants

This repository holds the offline solitaire games split out of
`godot-tetris`. One game is currently ported:

| Game | Status | Link to Rules / Details |
|---|---|---|
| Klondike Solitaire | Ported | [KLONDIKE_SOLITAIRE_RULES.MD](KLONDIKE_SOLITAIRE_RULES.MD); details: [rust/klondike/README.MD](../rust/klondike/README.MD) |

## Future ports

The remaining solitaire-family games still live in the `godot-tetris`
monorepo (`rust/pyramid`, `rust/golf`, `rust/golf_kids`,
`rust/tripeaks`, `rust/spider_solitaire`, `rust/canasta`) and can be
ported here following the same layout: a `rust/<game>/` workspace with
a display-independent `core/`, a GDNative module added to
`godot/solitaire_godot3/rust/`, and scenes under
`godot/solitaire_godot3/<game>/`.

## Refreshing Card Assets

The shared card SVGs under `godot/solitaire_godot3/assets/cards/` are
refreshed by the `klondike_update_cards` binary:

```bash
cargo run --manifest-path rust/klondike/Cargo.toml -p klondike_update_cards
```

It parses `rust/klondike/docs/ASSETS_USED.MD`, downloads one SVG every
5 seconds (honoring HTTP 429 Retry-After), and writes the files.
