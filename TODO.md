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
