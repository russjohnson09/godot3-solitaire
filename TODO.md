# TODO

## Refactor prep: testing before restructuring

A major code refactor is planned. Before it starts, the safety net
has to be in place: the refactor must produce **no formatting or
behavioral changes** — it exists to make the code maintainable, so
any visible difference is a regression.

The guards that must be green before and after each refactor step:

- `godot/solitaire_godot3/test.sh` — headless scene/widget/logic
  checks (run with `GODOT3=godot` on Windows).
- `scripts/capture-screenshots-docker.sh` — the visual-diff
  baselines; the docker path is authoritative because only the
  pinned image renders byte-stable pixels. A refactor must leave
  `git diff` on `screenshots/` empty.
- `cargo test`/`clippy` per `rust-checks.yml` for the Rust core.

Refactor work should land in small commits so a baseline or test
diff can be bisected to the step that introduced it.

## Export image for `export-all.yml` (deferred)

Same pattern as `Dockerfile.visual`: a pinned
`ghcr.io/russjohnson09/godot3-solitaire/export:latest` image with the
per-run setup baked in — xvfb + cross-gcc toolchains (mingw,
aarch64, armhf) + cross libc dev, the five `rustup target`s, the
Godot editor binary, and the export templates. Saves ~2-4min of
identical setup on every export run.

Notes for when it gets built:

- Android SDK: mount the runner's `$ANDROID_SDK_ROOT` into the
  container (`-v "$ANDROID_SDK_ROOT":/opt/android-sdk`) rather than
  baking an SDK into the image (~1-2GB).
- Bake the cargo registry too (like the `solitaire-cargo-registry`
  volume in `capture-screenshots-docker.sh`) to skip dependency
  downloads.
- sccache already covers the compile cache — the image is setup
  cost only, not build cost.
- Publish on `main` pushes alongside the visual image's publish job;
  PRs pull it with a build fallback, same filter pattern as
  `visual.yml`.
