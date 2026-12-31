# CI checks

Every workflow under `.github/workflows/` and what it gates.

## Required checks (branch protection on `main`)

`main` requires a pull request plus all of these checks passing
before merge. Force pushes and deletion are disabled; admins are
not exempt.

| Check | Workflow | What it verifies |
| --- | --- | --- |
| `Diff seeded screenshots against baselines` | `visual.yml` | Re-captures all 7 screenshot states x 3 targets inside the pinned `Dockerfile.visual` image and pixel-diffs them against the committed `screenshots/` baselines via `tools/image_diff.gd` (small epsilon for llvmpipe per-CPU drift; added/deleted files still hard-fail) |
| `Scene-tree smoke tests` | `build.yml` | Headless `tests/test_*.gd` scripts under `godot/solitaire_godot3/` |
| `Export all presets / Export all presets` | `export-all.yml` (called from `build.yml`) | Builds the GDNative lib for all targets and runs all five export presets end-to-end |
| `Check doc links` | `docs.yml` | `scripts/check-doc-links.sh` - every relative link/image in `*.md` resolves |

Important: a required check that never runs on a PR counts as
"Expected" forever and blocks the merge. So `docs.yml` runs on
every PR (not just doc changes) - a code PR can break doc links by
renaming a screenshot. Jobs that are *skipped* inside a running
workflow (e.g. the export job's change filter) report `skipped`,
which counts as passing - only a never-started workflow is a
problem.

## Non-required checks

| Check | Workflow | Notes |
| --- | --- | --- |
| `Rust tests and clippy` | `rust-checks.yml` | Runs only when the change filter detects `rust/` or GDNative changes; informational |
| `Publish visual-diff image` | `visual.yml` | Main-push only; publishes `ghcr.io/.../visual:latest` (see `GHCR_VISUAL_IMAGE.MD`) |
| `Resolve release version` | `release.yml` | Main-push only; takes the latest remote `v*` tag and bumps the patch, so every merge releases. The resolved version flows into the export job, which generates `version.txt`/`release_date.txt` (untracked) so tag, APK version/name+code and the watermark agree. Push a `v*` tag by hand to raise the floor |

## Agent-facing rules

- Run `sh scripts/check-doc-links.sh` before pushing markdown or
  screenshot-path changes.
- Regenerate baselines before pushing UI changes:
  `scripts/capture-screenshots.sh --local phone` first, then
  `scripts/capture-screenshots-docker.sh` for all targets.
- Never add a path filter (`paths:`) to a workflow that produces a
  required check.
