# App icon assets

The application icon is generated, not sourced - it is built from the
repo's own `assets/cards/Back01.svg` card art (CC0, provenance in
`rust/klondike/docs/ASSETS_USED.MD`) on the felt-green background
color sampled from `assets/textures/card_table_felt.png`.

Regenerate everything with `scripts/generate-app-icon.sh`:

- `app_icon_card.svg` + `.import` - the Back01 art re-imported at
  `svg/scale=4` so the source raster is 560x760.
- `app_icon_card.png` - that rasterization (intermediate).
- `app_icon_512.png` - master tile: felt bg, rounded corners, card.
- `app_icon_192.png` / `app_icon_round_192.png` - Android launcher
  icons (`launcher_icons/main*` in `export_presets.cfg`).
- `app_icon_fg_432.png` / `app_icon_bg_432.png` - Android adaptive
  icon layers (card inside the 66% safe zone, solid felt backdrop).
- `app_icon.ico` - Windows exe icon (PNG payloads at 256/48/32/16,
  packed by the `png-to-ico` Rust bin).
- `icon.png` - `application/config/icon` in `project.godot` (window
  and taskbar icon on desktop builds).
