# GHCR visual-diff image

The visual-diff check (`.github/workflows/visual.yml` +
`Dockerfile.visual`) renders seeded board screenshots inside ONE
pinned image - Godot screenshots are not pixel-stable across hosts
(GPU drivers, FreeType versions), so the image is the deterministic
renderer. The image itself is distributed through the GitHub
Container Registry (ghcr.io) as:

    ghcr.io/russjohnson09/godot3-solitaire/visual:latest

## How it flows

- **Push to `main`**: the `publish-image` job builds
  `Dockerfile.visual` (with the `type=gha` build cache) and pushes
  `visual:latest` to GHCR using the built-in `GITHUB_TOKEN`
  (`packages: write`). Free for this public repo.
- **Pull request**: the `visual` job does `docker pull` of the
  published image (~1min) instead of building (~10min), runs
  `capture-screenshots.sh` in it via `-v $PWD:/work`, and `git
  diff`s the result against the committed PNG baselines.
- **PR that edits `Dockerfile.visual` or `visual.yml`**: the
  `paths-filter` `image` output forces the build path - the PR must
  not run its screenshots against an image it just changed, and the
  pull also falls back to building when no image exists yet.
- **`workflow_dispatch` with `update-snapshots`**: same capture, but
  the regenerated PNGs are committed back to the branch - the
  escape hatch when the image's renderer/fonts legitimately drift.

## What lives where

| Piece | Where | Why |
|---|---|---|
| Deterministic render env (Godot 3.6.3, Mesa llvmpipe, FreeType) | `Dockerfile.visual` -> GHCR image | Byte-stable pixels |
| GDNative `.so` the scene loads | built on the `ubuntu-24.04` runner, staged into `bin/` | Same glibc as the `ubuntu:24.04` base; sccache makes it ~1min instead of a cold in-container build |
| Baseline PNGs | `godot/solitaire_godot3/screenshots/{klondike,phone,gamehat}/` | Committed; `.gdignore` keeps Godot from importing them |
| Capture harness | `tools/capture_klondike_screenshots.tscn` + `scripts/capture-screenshots.sh` | Drives the real board scene through fixed seeded states |

## Local use

`scripts/capture-screenshots-docker.sh` reproduces the whole CI path
with Docker running (see `scripts/start-docker.sh`): it builds the
`.so` for Linux in a throwaway `rust` container (the host may not be
Linux or have libclang), pulls `visual:latest` (falling back to a
local `Dockerfile.visual` build - set `VISUAL_BUILD_IMAGE=1` to force
it, e.g. when testing a Dockerfile edit), then `docker run`s the
image so baselines land in the committed dirs byte-identically to CI.
The script is what agents run after a deliberate UI change to refresh
baselines before pushing.

## Notes

- **Viewing the image in GitHub**: the repo page's right sidebar has
  a "Packages" section linking to the `visual` package page (tags,
  pull command, layer sizes). All packages for the account live
  under `github.com/users/russjohnson09/packages`; CLI equivalent:
  `gh api /user/packages?package_type=container`.
- The package inherits the repo's visibility (public) - anonymous
  pulls work; the workflow still logs in with `GITHUB_TOKEN`
  (`packages: read`) so it is unaffected by unauthenticated rate
  limits.
- `ubuntu-24.04` runner == `ubuntu:24.04` image base is load-bearing:
  the runner-built `.so` must link against the same glibc the image
  ships. If the image base ever changes, keep the `runs-on:` pin in
  `visual.yml` in step.
