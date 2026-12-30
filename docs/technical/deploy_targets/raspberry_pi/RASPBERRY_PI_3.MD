# Raspberry Pi 3 Model B as a deploy target

Target hardware: **Raspberry Pi 3 Model B** - quad-core ARMv8
(Cortex-A53) @ 1.2 GHz, **1 GB RAM**, Wi-Fi / Bluetooth 4.1
(community SKU SC0022).

The relevant question for `godot/solitaire_godot3` is not "can Godot run"
but "can it run *this* project": a 2D solitaire game driven by a Rust
GDNative extension.

## Verdict

**Godot 4 is blocked on this GPU; Godot 3.6/GLES2 is the supported
path.** Hardware testing (in the sibling `godot-tetris` repo, where
this project originated) shows that the Pi 3's VideoCore IV GPU only
exposes OpenGL ES 2.0 / OpenGL 2.1, while every Godot 4 renderer -
including the lowest-end Compatibility renderer - requires OpenGL ES
3.0 / OpenGL 3.3 or Vulkan. The GPU therefore cannot initialize any
Godot 4 renderer. See
[gles3_vs_gles2/](gles3_vs_gles2/) for the API-generation explanation
and [GODOT4_GPU_INCOMPATIBILITY.MD](GODOT4_GPU_INCOMPATIBILITY.MD) for
the measured evidence.

Software rendering was also measured: a real exported solitaire build
reached about 3-6 FPS at 1280x800 but about 24-28 FPS after being
resized to 480x320, at the cost of roughly 240-275% CPU and 287-300
MiB RSS - usable only as a fallback, not a real path. See
[GODOT4_SOFTWARE_RENDERING_BENCHMARK.MD](GODOT4_SOFTWARE_RENDERING_BENCHMARK.MD).

The remaining risks for the Godot 3 build - **RAM** (1 GB shared with
the OS, compositor, and game) and sustained CPU/thermals - still need
interactive validation on the physical display path, where GLES2 can
actually use the VideoCore IV (Xvfb cannot).

## Screen-size preview (GAME HAT panel)

The GAME HAT's panel is 480x320. To preview the board at that exact
size on a desktop without touching project settings:

```bash
./scripts/run-at-size.sh gamehat
```

The preset renders the panel's real 480x320 canvas, viewport-stretched
2x into a 960x640 window (fonts and layout are pixel-faithful, just
bigger); `--scale N` overrides the scale, `WxH` gives any literal
size. The script sets `KLONDIKE_WINDOW`/`KLONDIKE_SCALE` and execs
Godot (GODOT3 env var for the binary, same convention as test.sh);
`--touch` forces the touch layout.

## Why the project shape is light

- **The game is a 2D card scene.** Klondike is a DOM-free 2D scene
  with SVG card art; nothing here needs heavy 3D or modern renderer
  features.
- **The Rust core is small.** `klondike_core` is a pure rules crate -
  negligible CPU and RAM. There is no networking, auth, or online
  play in this project.
- **Textures scale down, not the project.** Card SVGs rasterize at
  ~300x420 (faces `svg/scale=0.4`, backs `2.2` - they share the
  `svg/scale` slot so their native sizes differ) **with mipmaps**:
  at the Pi's ~139px draw width the GPU samples a small mip level,
  while phones and desktop sample near-base - one import set serves
  every target. VC4 exposes `GL_OES_texture_npot`, so NPOT
  mipmap-filtered textures are legal on the GLES2 path (no po2
  fallback). The table felt is 512x512.
- **Low-processor mode.** The project enables Godot 3's
  `run/low_processor_mode`, appropriate for a mostly static,
  turn-based card scene.

## Godot 3.6 + GDNative on the Pi - what is already proven

A Godot 3.6 GDNative solitaire front-end (the TriPeaks
proof-of-concept in `godot-tetris`, since absorbed into that repo's
board-games project) ran successfully on the Pi 3: its headless
integration test loaded the real scene, exercised deterministic
seeded deals, stock draw, undo, and legal moves, and exited cleanly.
`klondike_core` + `KlondikeCore` use exactly the same crate/module
shape, so the same result is expected here.

The proof-of-concept needed two Pi-specific compatibility fixes,
both already applied in this repo:

- `gdnative` must be built with its `custom-godot` feature against
  the actual Godot 3.6 binary (or `--no-default-features` against the
  vendored `gdnative_api.json` for CI-type checks).
- The archived `gdnative-core` crate needs a local patch for
  zero-argument calls whose argument pointer is null under newer Rust
  compilers - that patch lives in `rust/vendor/` (see
  `rust/vendor/README.md`).

The first native ARM64 build takes roughly 9 minutes on the Pi 3;
incremental builds are much faster.

## Export / build path

1. **Export template.** Use a stock Godot 3.6 export-template set.
   In the Linux/X11 export preset, set the architecture dropdown to
   **`arm64`** or **`arm32`** (default is `x86_64`). Download the
   matching templates via *Project -> Manage Export Templates* on a
   dev machine. `export_presets.cfg` is gitignored - generate it
   before exporting.

2. **Architecture choice depends on the Pi OS:**
   - **`arm64`** - requires a 64-bit ARM OS. Raspberry Pi OS
     only became 64-bit by default in late 2023; older installs and
     most tutorials still ship 32-bit.
   - **`arm32`** - the safe choice for stock Raspberry Pi OS
     regardless of age.
   - Rule of thumb: pick `arm64` only after confirming
     `uname -m` prints `aarch64` on the target.

3. **GDNative library.** `solitaire_godot3.gdnlib` declares the Linux
   64-bit cdylib path (`Server.64=`/`X11.64=` -> `bin/
   libsolitaire_godot3.so`) and a 32-bit path (`X11.32=` ->
   `bin/arm32/libsolitaire_godot3.so`, kept separate so a 32-bit
   build can't clobber the 64-bit one). Build the
   `godot/solitaire_godot3/rust` crate natively on the Pi -
   `./build.sh` detects an `armv6l`/`armv7l`/`armhf` host and stages
   into `bin/arm32/` automatically - or cross-compile for
   `aarch64-unknown-linux-gnu` (linker: `aarch64-linux-gnu-gcc`) and
   stage by hand. The export then copies whatever the platform's
   entry points at, so stage the *matching-arch* .so before
   exporting each Pi preset.

4. **Run environment.** Needs an X11 or Wayland session plus audio:
   - Raspberry Pi OS with desktop, or a lighter distro; run the
     export with `DISPLAY` set.
   - Alternative for Pi OS Lite (no X): the sibling `godot3-platform`
     repo runs Pi builds through FRT (KMS/DRM) export templates with
     an `FRT.64` gdnlib entry - worth adopting if a desktop session
     proves too heavy for the 1 GB budget.
   - Audio: Pi 3 audio goes through ALSA/PulseAudio to HDMI or the
     3.5 mm jack (no dedicated DAC; quality is mediocre). The
     card-drop WAVs in `assets/audio/` will work, but verify
     `AudioServer.get_output_latency()` doesn't break gameplay-feel
     assumptions.

## Constraints and risks

- **RAM is tight.** 1 GB total. The software-rendered board-game
  measurement peaked around 287-300 MiB RSS for the game process
  before OS/compositor overhead. Avoid the editor on-device, close
  other apps, and test the launcher -> board -> new-game flow for OOMs.
- **Performance.** Cortex-A53 @ 1.2 GHz is slow by desktop
  standards. With Godot 3/GLES2 the rasterization load goes to the
  GPU on the physical display path - validate actual card dragging
  in a release build rather than assuming a 30 FPS floor.
- **Thermals/power.** Undervolted or poorly powered Pi 3s
  throttle; use a good 5 V/2.5 A supply. Not a software issue but
  will be blamed on the port if ignored.
- **32-bit caveats.** If forced to `arm32`, address space is
  ~3 GB - fine for this project, but it rules out any future
  memory-heavy feature.

## What to verify on hardware

- [ ] `uname -m` on the target; choose `arm64` vs `arm32` export
- [ ] The GDNative `.so` built for the right triple and loaded
      (no "GDNative library not found" in the log)
- [ ] `main.tscn` launches the klondike board (desktop variant) and a
      fresh deal is playable at acceptable fps; record fps
- [ ] Card pick-up/drop and stock draw feel responsive
- [ ] Audio output path chosen (HDMI vs jack) and latency acceptable
- [ ] New game / undo cycle doesn't grow memory (`/proc/meminfo`,
      `top`)

## Related

- [`gles3_vs_gles2/`](gles3_vs_gles2/) - why Godot 3/GLES2 can use
  the Pi 3 GPU but Godot 4 cannot
- [`GODOT4_GPU_INCOMPATIBILITY.MD`](GODOT4_GPU_INCOMPATIBILITY.MD) -
  measured hardware evidence and smoke-test results
- [`GODOT4_SOFTWARE_RENDERING_BENCHMARK.MD`](GODOT4_SOFTWARE_RENDERING_BENCHMARK.MD) -
  real solitaire FPS, CPU, and memory measurements
- `godot/solitaire_godot3/build.sh` - extension build + `bin/`
  staging script (builds the `solitaire_godot3` workspace)
- Godot docs: "Exporting for Linux" (architecture list, arm64/arm32)
