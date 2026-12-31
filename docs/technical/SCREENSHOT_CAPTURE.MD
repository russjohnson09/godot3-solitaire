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
instances the real `klondike/board.tscn`, drives it through eight
seeded states (new game, settings open, card-back picker, settings
scrolled to the bottom, in-progress, auto-check offered, win-bounce
mid-cascade, game-over; `KLONDIKE_SCREENSHOT_SEED`, default 1) and writes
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

## Captured stamps

The script writes fixed watermark stamps before every run:
`version.txt`=`1.0.0`, `release_date.txt`=`2027-01-01`. Both files
are generated at export time (untracked; a plain run shows `dev`),
so without the fixed values a baseline would pick up whatever stamp
happened to be in the checkout and the diff would break on a string
that is not a UI change.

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
reproducible. Two separate causes, two separate mitigations:

- **Thread scheduling**: llvmpipe bins screen tiles across threads
  and a handful of edge pixels can land differently run-to-run.
  `capture-screenshots.sh` exports `LP_NUM_THREADS=1` to remove the
  scheduling variance (slower, irrelevant for still captures - do
  not set it on interactive runs).
- **Per-CPU JIT**: llvmpipe JIT-compiles its rasterizer for the host
  CPU, so two machines with different ISAs produce +/-1 LSB
  differences on anti-aliased edge pixels *deterministically* - the
  same files drift by the same 1-2 pixels every run. Threads do not
  fix this.

Because the JIT drift is inherent, the visual-diff check is NOT a
byte-exact `git diff`: `tools/image_diff.gd` runs inside the pinned
image and compares baselines to captures per-pixel with a channel
epsilon (4) and a hard ceiling (32 = real content change), failing
past 0.1% of pixels. Added/deleted baseline files still hard-fail
via `git status`. Net effect: edge-pixel jitter passes, any
meaningful layout/content change does not.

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
- **The win cascade is deterministic only via `manual` +
  `advance()`.** The bounce sim steps fixed 1/60s ticks; setting
  `WinBounce.manual` before triggering the win freezes wall-clock
  stepping so `advance(N)` produces a reproducible trail (the RNG is
  seeded from the deal seed). A plain run lets `_process` feed real
  deltas instead.
