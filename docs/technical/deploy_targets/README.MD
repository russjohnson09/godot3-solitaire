# Deploy targets

Notes on which platforms `godot/solitaire_godot3` (and its Rust
crates) can plausibly target, what each target requires, and what is
likely to work well.

| Target | Doc | Status |
|---|---|---|
| Raspberry Pi 3 Model B (arm64/arm32 Linux) | [raspberry_pi/](raspberry_pi/) | Godot 4 blocked — GLES2-only GPU; the project is Godot 3.6/GLES2 |
| Windows / Linux x86_64 / Android | Godot 3 export templates | Not yet configured — `export_presets.cfg` is gitignored and not yet generated for this project |

Add one file per target as they are investigated; keep each doc
focused on: hardware facts, export/build steps, constraints, and a
"what to verify" checklist.
