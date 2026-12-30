# Android as the primary deploy target

Primary target: **Android phones/tablets** - the board's touch UI is
built for it (grown fonts, finger-sized tap targets, display
safe-area insets; see `_apply_touch_ui`/`_apply_safe_area` in
`godot/solitaire_godot3/klondike/board.gd`).

Reference phone: **Moto G Stylus 5G (2024)** - 2400x1080, 20:9,
~395ppi, center hole-punch camera. The `phone` / `moto-g-stylus`
screen-size preset is this device (see "Screen-size preview"
below).

## What the project already does for Android

- `main.gd` routes to `klondike/board.tscn` on every target - one
  scene for all of them, and the board script adapts for
  `OS.get_name() == "Android"` itself (touch scaling, safe-area
  insets, Back-quits-at-top-level).
- `board.gd` scales the top bar and overlay panels via
  `_apply_touch_ui()` (TOUCH_FONT_SCALE/TOUCH_TAP_MIN) when
  `_is_touch_ui()` is true, and insets the layout for notches and
  gesture bars.
- Back button: `ui_cancel` includes `KEY_BACK` (scancode 16777280),
  so Back closes an open panel and, at the board's top level, quits
  the app - routing through `main.tscn` would just re-deal.
- `project.godot` locks `window/handheld/orientation="landscape"`;
  the preset also sets `screen/orientation=0` (landscape) and
  `screen/immersive_mode=true`.
- Godot's touch-to-mouse emulation (on by default) feeds taps into
  the board's `InputEventMouseButton` handlers - pick/drop and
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
  `android`).

## Release signing

**One key per project.** Sharing a single signing key across apps
works - Android's install identity is package name + key, so any key
can sign any app - but a dedicated key limits blast radius if it
leaks, and lets this project be handed off without handing over the
signing identity of every other app that key signs.

The release keystore is generated once, then reused for every
release export so the installed app can be updated:

```bash
./scripts/create-release-keystore.sh   # -> keystores/release.keystore
```

(a wrapper for the `create-release-keystore` Rust bin in
`rust/tools/`; set `RELEASE_KEY_ALIAS`/`RELEASE_KEY_PASSWORD` to run
it non-interactively).

- `keystores/` is **gitignored** and lives at repo root - outside
  `godot/` so it can never be bundled into an export.
- `export_presets.cfg` **is committed**, but all `keystore/*` fields
  stay empty in the committed file - credentials are injected at
  export time and must never be committed.
- To export a signed release locally, fill the three fields in the
  editor's Android preset (path `../../keystores/release.keystore`,
  user `release`, the keystore password) or inject them before the
  export - the same trick CI would use:

  ```bash
  PW=$(cat keystores/release-password.txt)
  cd godot/solitaire_godot3
  sed -i 's|^keystore/release=""|keystore/release="../../keystores/release.keystore"|;
          s|^keystore/release_user=""|keystore/release_user="release"|;
          s|^keystore/release_password=""|keystore/release_password="'"$PW"'"|' \
      export_presets.cfg
  godot --path . --export "Android" dist/klondike-release.apk
  ```

  Afterwards restore the fields to `""` before committing
  (`git checkout -- export_presets.cfg`), or keep them filled locally
  and never stage the file.
- **CI always release-exports** (no debug APKs): `build.yml` decodes
  the `ANDROID_KEYSTORE_BASE64` repo secret into
  `keystores/release.keystore` and injects `ANDROID_KEY_ALIAS` /
  `ANDROID_KEY_PASSWORD` into the preset before `--export`. If any of
  the three secrets is missing the job fails loudly.
- **Back up the keystore and its password together.** Losing either
  means existing installs can never be updated - Android rejects an
  update signed by a different key.

## Build the GDNative library

```bash
(cd godot/solitaire_godot3 && NO_DEFAULT_FEATURES=1 ./build.sh --android)
```

This cross-compiles `solitaire_godot3` for `aarch64-linux-android`
and `armv7-linux-androideabi` at `ANDROID_API` (default 21 - the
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

`export_presets.cfg` is gitignored - create an Android preset in the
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
| keystore/debug* | empty (editor-settings debug keystore signs it) |
| keystore/release* | empty in the committed file - inject at export time, see "Release signing" |

Then:

```bash
godot --path godot/solitaire_godot3 --export-debug "Android" dist/klondike-debug.apk
adb install -r dist/klondike-debug.apk
```

The export embeds the staged `.so` per ABI under `lib/<abi>/` -
`unzip -l` the APK to confirm both are present. Verify the signer
with `apksigner verify --print-certs` - should print
`CN=klondike-solitaire` for release builds.

## Screen-size preview (desktop)

Preview the phone layout without a device: `scripts/run-at-size.sh`
sizes the window via `KLONDIKE_WINDOW` (`main.gd`), `--touch` forces
the touch layout (`KLONDIKE_TOUCH_UI=1`), and `--insets l,t,r,b`
fakes notch/gesture-bar insets in canvas units
(`KLONDIKE_SAFE_INSETS`):

```bash
./scripts/run-at-size.sh phone --touch --insets 0,0,0,32
# Moto G Stylus 5G (2024): the preset already carries its insets
# (camera band left + gesture bar bottom); --insets overrides:
./scripts/run-at-size.sh moto-g-stylus --touch
./scripts/run-at-size.sh moto-g-stylus --touch --insets 105,0,0,60
```

Presets render the device's REAL canvas, viewport-stretched so the
preview is pixel-faithful: `gamehat` (480x320 at 2x, the Pi 3B
GAME HAT panel), `phone` / `moto-g-stylus` (2400x1080 at 0.5x),
`phone-tall` (2340x1080 at 0.5x); `--scale N` overrides the scale,
or pass a literal `WxH` for 1:1.

The reference phone's real cutout geometry comes from the "boston"
(XT2419) device tree: `config_mainBuiltInDisplayCutout` is a
**100x105px** region centered on the top edge (portrait
`status_bar_height` is the same 105px), and its gesture bar is
24dp ~ **60px** at 2.5 density - so landscape insets are
**105,0,0,60**, the preset's baked-in default
(`evoxdl/android_device_motorola_boston` on GitHub). `OS.
get_window_safe_area()` reads these on the device itself;
`--insets` only previews them on desktop.

## Emulator preview (real Android insets)

An AVD reports REAL `OS.get_window_safe_area()` values, unlike the
`--insets` estimates. `Medium_Phone_API_36.0` is 2400x1080 (the
reference phone's canvas, 420dpi vs its 395ppi):

```bash
# SDK paths (Windows): %LOCALAPPDATA%\Android\Sdk\{emulator,platform-tools}
emulator -list-avds
emulator -avd Medium_Phone_API_36.0 -no-window -no-audio \
    -gpu swiftshader_indirect &
adb wait-for-device && adb shell getprop sys.boot_completed   # waits for "1"
adb install -r godot/solitaire_godot3/dist/klondike-debug.apk
adb shell am start -n dev.solitaire.klondike/com.godot.game.GodotApp
adb exec-out screencap -p > /tmp/board.png                    # framebuffer shot
adb shell dumpsys window | grep -i -A20 'InsetsState'         # real inset frames
adb emu kill                                                  # when done
```

Measured on `Medium_Phone_API_36.0` (landscape, gesture nav):
status/nav bars inset **63px** top and bottom (24dp at 420dpi),
edge-swipe zones 78px left/right, **no display cutout** by
default (its ScreenDecorOverlay is rounded-corner only).

The AVD CAN fake a cutout - the same overlay Developer Options
toggles ("Simulate a display with a cutout"):

```bash
adb shell cmd overlay list | grep -i cutout   # hole/tall/corner/...
adb shell cmd overlay enable com.android.internal.display.cutout.emulation.hole
```

The `hole` overlay produces a real `DisplayCutout` - landscape
`get_window_safe_area()` then reports a **136px** left inset and
the board shifts right exactly like the phone. Its geometry is
generic (~52dp, bigger than the boston spec's 105px), so it
verifies the inset plumbing, not the exact numbers; the preset
uses the device-tree values instead. For ground truth on the
reference phone itself: `adb shell dumpsys display` /
`dumpsys window` on the device, or read
`OS.get_window_safe_area()` in the running app.

For image comparisons, feed the emulator board's seed watermark
back to the capture tool so both render the same deal:

```bash
KLONDIKE_SCREENSHOT_SIZE=2400x1080 KLONDIKE_SCREENSHOT_SEED=<seed> \
    godot --resolution 2400x1080 --path godot/solitaire_godot3 \
    res://tools/capture_klondike_screenshots.tscn
```

## Constraints and risks

- **armv7 is 32-bit** - fine here (tiny state), it only limits
  future memory-heavy features on legacy phones.
- **Texture memory** is sized for the Pi floor (see
  `raspberry_pi/`); card textures are mipmapped so high-DPI phones
  still sample near full resolution.
- **Audio latency** varies by device; card-place sounds are short
  WAVs, low sensitivity.
- Keep `vram_compression/import_etc=true` (GLES2) so any future
  VRAM-compressed imports use ETC on mobile.

## What to verify on a device

On the reference phone (Moto G Stylus 5G 2024) where possible:

- [ ] APK installs and launches; landscape lock holds; camera band
      and gesture bar don't cover the top bar or either corner
      watermark (compare with `--insets 105,0,0,60` preview)
- [ ] Cards are sharp (mip level near draw size), no shimmering
      while dragging
- [ ] Tap targets comfortable; drag-mode moves cards; pick/drop mode
      works if toggled in Settings
- [ ] Back button: closes an open panel, quits at top level
- [ ] Audio plays through the device output
- [ ] New game / undo cycle doesn't grow memory (`adb shell dumpsys
      meminfo dev.solitaire.klondike`)
