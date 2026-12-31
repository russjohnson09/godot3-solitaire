# TODO

<!--
Format for new items (see AGENTS.md "TODO items"):

  ## <Short title>

  > Prompt: "<the user's original prompt, verbatim>"

  <context, design notes, acceptance criteria>

- Record the original prompt verbatim alongside every item - it is
  the intent and the acceptance criteria.
- Commit the TODO addition immediately, on whatever branch it was
  discussed.
- Remove the item (not just check it off) when complete, in the
  commit that completes it.
-->

## Win animation: bouncing cards

> Prompt: "another todo item completing the game should give you a
> bouncing cards animation similar to windows solitaire."

On game win, play the classic cascading/bouncing-cards animation
(cards spilling off the foundations with gravity + edge bounces)
before showing the game-over panel. Needs a wall-clock animation
path - the board is currently fully static, so this is the first
frame-driven code; keep it out of the deterministic core.

Reference + algorithm (reverse-engineered re-implementation, with a
live demo): <https://zeke.sikelianos.com/solitaire/> - one card at a
time leaves a foundation pile, constant horizontal velocity (random
left/right) + upward launch, gravity per frame, floor bounce at
~0.85 restitution. The signature trails come from never clearing
the framebuffer - each card paints over the previous positions, so
the cascade builds itself. In Godot 3 that means drawing onto a
persistent ImageTexture/Viewport without clearing, not tweening
live card nodes.

## Refactor prep: testing before restructuring

> Prompt: "there is going to probably be some major code
> refactoring but before that I want to get testing in place. A lot
> of these changes should result in no formatting or behavioral
> changes and are just there to make the code maintainable. So put
> that in as a TODO item in the repo."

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

> Prompt: "export all presets shouldn't use the same image but it
> should probably use a new image to speed things up? ... Add it as
> a todo but not right this moment."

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
