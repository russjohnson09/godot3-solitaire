# Windows as a deploy target

Secondary target: **Windows x86_64 desktop** - also the natural dev
platform on a Windows machine.

## Build the GDNative library

```bash
(cd godot/solitaire_godot3 && ./build.sh)
```

A host `cargo build` produces `rust/target/debug/
solitaire_godot3.dll`, staged to `bin/solitaire_godot3.dll` - the
gdnlib's `Windows.64` entry. Release exports should use a release
build (`cargo build --release`, copy `release/solitaire_godot3.dll`
to the same path).

## Export preset settings

`export_presets.cfg` is gitignored - create a Windows preset with:

| Field | Value |
|---|---|
| platform | Windows Desktop |
| export_filter / exclude_filter | all_resources; `res://tests/*,res://tools/*,res://screenshots/*` |
| binary_format/64_bits | true |
| binary_format/embed_pck | false (ships `klondike-windows.pck` next to the exe) |
| application/modify_resources | false, unless `rcedit` is configured (icon/version stamping) |

Then:

```bash
godot --path godot/solitaire_godot3 --export "Windows Desktop" dist/klondike-windows.exe
```

The export places `solitaire_godot3.dll` (the gdnlib dependency)
next to the exe automatically - ship all three files together.

## Constraints and risks

- Window is resizable; the layout fits cards to the BoardArea width
  (`_compute_layout`), so arbitrary aspect ratios work - landscape
  is the intended shape.
- Card textures are mipmapped; fullscreen on a hi-DPI monitor
  samples near base resolution, a smaller window samples a mip -
  no per-target settings needed.

## What to verify

- [ ] `dist/klondike-windows.exe` + `.pck` + `solitaire_godot3.dll`
      launch together; a fresh deal is playable
- [ ] Maximizing/fullscreen rescales cards without blur crawl
      (mipmapped textures)
- [ ] Esc opens/closes panels then returns to the launcher
- [ ] Settings persist across restarts (`user://klondike_settings.cfg`
      resolves under `%APPDATA%/Godot/...`)
