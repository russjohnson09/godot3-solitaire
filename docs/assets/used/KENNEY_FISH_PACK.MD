# Card-back sprites - Kenney "Fish Pack"

Vector sprites vendored for the composed "fish tank" card back
(`Back11.svg`), adopted 2027-01-01. `scripts/generate-card-backs.py`
embeds the sprite path data in translate/scale/flip transforms -
the game only ever ships the composed back, not the raw sprites.

| Field | Value |
|---|---|
| Asset | Fish Pack |
| Author | Kenney (<https://kenney.nl>) |
| Source | <https://kenney.nl/assets/fish-pack> (`kenney_fish-pack.zip`, `Vector/*.svg`, 64x64 single-path sprites) |
| License | **CC0 1.0 Universal** - public domain; commercial use, modification, and redistribution all permitted, no attribution required |
| Format | SVG (vendored as-is under `godot/solitaire_godot3/assets/cards/back_src/kenney_fish/`) |
| Date verified | 2027-01-01 |

## Files used (in `godot/solitaire_godot3/assets/cards/back_src/kenney_fish/`)

| Bundled file | Used by |
|---|---|
| `fish_blue.svg` | `Back11.svg` (two fish, one flipped) |
| `fish_orange.svg` | `Back11.svg` (hero fish) |
| `background_seaweed_a.svg` | `Back11.svg` (left seaweed) |
| `background_seaweed_c.svg` | `Back11.svg` (right seaweed, flipped) |
| `background_terrain_top.svg` | `Back11.svg` (sand mound) |
| `bubble_a.svg` | `Back11.svg` (bubbles) |
| `bubble_b.svg` | `Back11.svg` (bubbles) |
| `bubble_c.svg` | `Back11.svg` (bubbles) |

Regenerate the composed back with
`python scripts/generate-card-backs.py`, then copy the `.svg.import`
sidecar pattern from an existing back (the `.stex` name is
`md5("res://assets/cards/<name>")`).

### Unused alternates (still in the zip, not vendored)

The pack also ships more fish colours, background terrain pieces,
and UI sprites - adopt on the same CC0 terms if a future back or
scene needs them.

## License checklist

- [x] Source URL resolves to the original listing.
- [x] License confirmed CC0 on the asset page ("License: CC0").
