# Android as the primary deploy target

Primary target: **Android phones/tablets** — the board's touch UI is
built for it (grown fonts, finger-sized tap targets, display
safe-area insets; see `_apply_touch_ui`/`_apply_safe_area` in
`godot/solitaire_godot3/klondike/board.gd`).

## What the project already does for Android

- `main.gd` routes to `klondike/board_android.tscn` on
  `OS.get_name() == "Android"` — a scene whose root instances
  `board.tscn`, so Android runs the same board code (the variant is
  the seam for future phone-specific layout).
- `board.gd` scales the top bar and overlay panels via
  `_apply_touch_ui()` (TOUCH_FONT_SCALE/TOUCH_TAP_MIN) when
  `_is_touch_ui()` is true, and insets the layout for notches and
  gesture bars.
- Back button: `ui_cancel` includes `KEY_BACK` (scancode 16777280),
  so Back closes an open panel and, at the board's top level, quits
  the app — routing through `main.tscn` would just re-deal.
- `project.godot` locks `window/handheld/orientation="landscape"`;
  the preset also sets `screen/orientation=0` (landscape) and
  `screen/immersive_mode=true`.
- Godot's touch-to-mouse emulation (on by default) feeds taps into
  the board's `InputEventMouseButton` handlers — pick/drop and
  drag-mode both work unmodified.

## Toolchain

- Android SDK with an NDK installed under `<sdk>/ndk/<version>`
  (NDK 30 verified; `ANDROID_NDK_HOME`/`ANDROID_NDK_ROOT` or the
  standard SDK dirs are auto-detected).
- Rust targets: `rustup target add aarch64-linux-android
  armv7-linux-androideabi`.
- Godot editor settings (`Editor > Editor Settings > Export >
  Android`): `android_sdk_path`, `java_sdk_path`, and a debug
  keystore (`debug_keystore`, user `androiddebugkey`, pass
  `android`). Release signing needs a real keystore — set it in the
  preset fields (kept out of the repo; the file is gitignored).

## Build the GDNative library

```bash
(cd godot/solitaire_godot3 && NO_DEFAULT_FEATURES=1 ./build.sh --android)
```

This cross-compiles `solitaire_godot3` for `aarch64-linux-android`
and `armv7-linux-androideabi` at `ANDROID_API` (default 21 — the
first API with 64-bit ABIs) and stages:

```
bin/android/arm64-v8a/libsolitaire_godot3.so
bin/android/armeabi-v7a/libsolitaire_godot3.so
```

matching the gdnlib's `Android.arm64-v8a` / `Android.armeabi-v7a`
entries. Two NDK quirks `build.sh` handles, both in
`gdnative-sys`'s bindgen step: the host libclang needs the NDK's
builtin-header dir (`toolchains/llvm/prebuilt/<host>/lib/clang/*/
include`) and a *versioned* `--target` triple, passed via
`BINDGEN_EXTRA_CLANG_ARGS`; and armv7's per-ABI sysroot dir is
`arm-linux-androideabi`, not the `armv7-linux-androideabi` triple
the build script guesses.

## Export preset settings

`export_presets.cfg` is gitignored — create an Android preset in the
editor (or copy one from another machine) with:

| Field | Value |
|---|---|
| platform | Android |
| export_filter / exclude_filter | all_resources; `res://tests/*,res://tools/*,res://screenshots/*` |
| architectures | arm64-v8a + armeabi-v7a |
| package/unique_name | `dev.solitaire.klondike` |
| version/name | `1.0` |
| screen/orientation | 0 (landscape) |
| screen/immersive_mode | true |
| keystore/* | empty for debug (editor-settings keystore signs it) |

Then:

```bash
godot --path godot/solitaire_godot3 --export-debug "Android" dist/klondike-debug.apk
adb install -r dist/klondike-debug.apk
```

`--export` (release) needs `keystore/release*` set in the preset.
The export embeds the staged `.so` per ABI under `lib/<abi>/` —
`unzip -l` the APK to confirm both are present.

## Constraints and risks

- **armv7 is 32-bit** — fine here (tiny state), it only limits
  future memory-heavy features on legacy phones.
- **Texture memory** is sized for the Pi floor (see
  `raspberry_pi/`); card textures are mipmapped so high-DPI phones
  still sample near full resolution.
- **Audio latency** varies by device; card-place sounds are short
  WAVs, low sensitivity.
- Keep `vram_compression/import_etc=true` (GLES2) so any future
  VRAM-compressed imports use ETC on mobile.

## What to verify on a device

- [ ] APK installs and launches; landscape lock holds; notch/gesture
      bar don't cover the top bar or seed watermark
- [ ] Cards are sharp (mip level near draw size), no shimmering
      while dragging
- [ ] Tap targets comfortable; drag-mode moves cards; pick/drop mode
      works if toggled in Settings
- [ ] Back button: closes an open panel, quits at top level
- [ ] Audio plays through the device output
- [ ] New game / undo cycle doesn't grow memory (`adb shell dumpsys
      meminfo dev.solitaire.klondike`)
