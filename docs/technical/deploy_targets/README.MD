# Deploy targets

Notes on which platforms `godot/solitaire_godot3` (and its Rust
crates) can plausibly target, what each target requires, and what is
likely to work well.

**Android is the primary target** — the board's touch UI (grown
fonts, finger-sized controls, safe-area insets) is designed for it.
Windows and Raspberry Pi 3 are supported secondaries; the Pi is the
performance floor every feature is measured against.

| Target | Doc | Status |
|---|---|---|
| Android (arm64-v8a + armeabi-v7a) | [android/](android/) | **Primary.** GDNative .so builds via `./build.sh --android`; debug APK export verified |
| Windows x86_64 | [windows/](windows/) | Supported. `build.sh` produces the dll; export preset verified |
| Raspberry Pi 3 Model B (arm64/arm32 Linux) | [raspberry_pi/](raspberry_pi/) | Supported, perf floor. Godot 4 blocked — GLES2-only GPU; the project is Godot 3.6/GLES2 |
| Linux x86_64 (desktop/dev) | — | Works as the dev platform; `X11.64` gdnlib entry, stock template export |

Per-target export settings are documented in each target's page.
`export_presets.cfg` is gitignored (Godot 3 stores keystore
credentials in it), so generate the presets from those settings — a
ready-made file may also be copied from a dev machine that has them.

## Shared pipeline

1. Build the GDNative library for the target (`./build.sh`,
   `./build.sh --android`, or a native build on the Pi) — it stages
   into `godot/solitaire_godot3/bin/` where the `.gdnlib` looks for
   it. An export fails if the *target platform's* gdnlib entry has
   no staged file; entries for other platforms don't matter.
2. Run `godot --path godot/solitaire_godot3 --export "<preset>" out`
   (or `--export-debug`). Headless exports need `--no-window` plus
   a display or xvfb.
3. Texture budget: card art imports at 300x420 (faces) / ~308x418
   (backs) with mipmaps — the mip chain is what scales each target's
   draw size down cleanly (the Pi samples a ~140px mip; phones and
   desktop sample near-base). See the Pi doc for why.

Add one file per target as they are investigated; keep each doc
focused on: hardware facts, export/build steps, constraints, and a
"what to verify" checklist.
