# Screenshot capture

Seeded, deterministic board screenshots back the visual-diff CI check
(`visual.yml`) and are also the fastest way for a human - or an AI
agent that can read images - to check that a menu or layout actually
looks right. Three capture paths, same underlying tool:

| Path | Command | Output | Use for |
|---|---|---|---|
| Local preview | `scripts/capture-screenshots.sh --local [target]` | `screenshots/local/` (gitignored, disposable) | Eyeballing layout, AI image review |
| Baselines | `scripts/capture-screenshots-docker.sh` | `screenshots/{klondike,phone,gamehat}/` (committed) | Regenerating baselines before pushing a UI change |
| CI | `visual.yml` runs the script inside `Dockerfile.visual` | same committed dirs | Diffing PR output against baselines |

The capture tool is `tools/capture_klondike_screenshots.tscn`: it
instances the real `klondike/board.tscn`, drives it through seven
seeded states (new game, settings open, card-back picker, settings
scrolled to the bottom, in-progress, auto-check offered, game-over;
`KLONDIKE_SCREENSHOT_SEED`, default 1) and writes
`NN-name.png` per state via `Image.save_png()`. `capture-screenshots.sh`
runs it three times - desktop 1280x800, the reference phone
2400x1080 with `KLONDIKE_TOUCH_UI=1` + `KLONDIKE_SAFE_INSETS`, and the
GAME HAT panel 480x320 - with `KLONDIKE_SCREENSHOT_DIR` picking the
output subdir.

## Why xvfb (and when it is not needed)

xvfb is a *display* requirement, not an OS requirement. The capture
reads pixels back with `get_viewport().get_texture().get_data()`, and
Godot 3 only fills that texture when the viewport is actually
rendering and presenting frames. There is no headless-but-still-
renders mode in Godot 3:

- `-s` script mode and the "server" binary use a dummy rasterizer -
  the viewport texture stays empty or the readback blocks (this is
  the "run it windowed, not `-s` headless" note in AGENTS.md).
- `Viewport.get_texture()` has no offscreen escape hatch; it goes
  through the same rasterizer.
- Godot 4 can render headless on a real GPU, but this project is
  pinned to 3.6 / GLES2.

So per environment:

- Windows/macOS dev box: the window presents natively - xvfb is
  absent and the script skips it (a real game window pops up briefly
  per pass; that is expected).
- Linux with a desktop: also fine without xvfb.
- CI container / display-less Linux: `xvfb-run` supplies a virtual
  display. The script auto-detects it (`command -v xvfb-run`).

## UI-change workflow

Iterate locally on the phone pass first -
`capture-screenshots.sh --local phone` - because the touch layout and
safe-area insets are where formatting problems show up earliest (and
a single-target local pass is seconds). Once the phone shots look
right, run `capture-screenshots-docker.sh` to confirm all three
targets in the pinned image and commit the result.

## Why local output is not a baseline

Even with the same scene and seed, PNGs differ across machines: GPU
drivers (dithering, filtering) and FreeType versions (glyph
rasterization) shift individual pixels. The pinned `Dockerfile.visual`
image freezes those inputs (llvmpipe software GL + pinned FreeType +
pinned Godot 3.6.3), which is what makes `git diff` on the baselines
meaningful. A native run is for looking at, never for committing -
`screenshots/local/` is gitignored to make that hard to do by
accident. See `GHCR_VISUAL_IMAGE.MD` for the image-publish flow.

### llvmpipe edge-pixel drift

Even inside the pinned image, captures are not perfectly
reproducible unless `LP_NUM_THREADS=1` is set
(`capture-screenshots.sh` exports it). llvmpipe parallelizes
rasterization across threads by binning screen tiles; with multiple
threads a handful of edge pixels (anti-aliased glyph/card borders)
can land differently between two runs of the *same* binary on the
*same* image. Observed magnitude: 1-2 differing pixels in a 2400x1080
frame, always on edge pixels - which is enough to fail the
byte-exact `git diff` gate. Forcing one thread removes the
scheduling variance entirely. The cost is slower rendering, which
does not matter for a handful of still captures; do not set it on
interactive runs.

## Gotchas

- **No `--rendering-driver` flag.** The Windows Godot 3.6 build is
  GLES2-only; passing `opengl3` silently demotes the positional scene
  argument to a plain project run - the game window opens and the
  capture never executes. `project.godot` already pins GLES2.
- **Positional scene arg must be a relative OS path**
  (`tools/capture_klondike_screenshots.tscn`), not `res://...` - Godot
  treats `res://` as a project path and falls back to the main scene.
- **The editor scan never exits on its own** - `timeout` kills it and
  exit 124 is expected (`xvfb-run -a timeout -k 10 120 godot -e
  --no-window`). It regenerates the `.import/` cache the captures
  need.
- **A running Godot editor can stall captures** (project/import locks
  and stray `godot` processes). If a run hangs, close the editor and
  kill leftover `Godot_v3.6*` processes before retrying.
- **Windows GUI binary drops `print()`** - capture progress also goes
  to `user://capture-progress.log` when stdout is empty.
