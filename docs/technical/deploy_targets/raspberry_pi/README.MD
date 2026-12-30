# Raspberry Pi deploy targets

Documentation for running `godot/solitaire_godot3` (and its Rust
GDNative extensions) on Raspberry Pi hardware. These docs are the
reason the project is Godot 3.6/GLES2 rather than Godot 4.

| Doc | Contents |
|---|---|
| [RASPBERRY_PI_3.MD](RASPBERRY_PI_3.MD) | Pi 3 Model B feasibility, export/build path, constraints |
| [GPU_USE.MD](GPU_USE.MD) | VC4/V3D GPU, GLES2 limits, CMA memory, texture budgets, ETC2, scene-swap crash analysis |
| [GODOT4_GPU_INCOMPATIBILITY.MD](GODOT4_GPU_INCOMPATIBILITY.MD) | Confirmed hardware incompatibility between the Pi 3's VideoCore IV and every Godot 4 renderer |
| [GODOT4_SOFTWARE_RENDERING_BENCHMARK.MD](GODOT4_SOFTWARE_RENDERING_BENCHMARK.MD) | Measured llvmpipe software-rendering performance — why software fallback is not viable |
| [gles3_vs_gles2/README.MD](gles3_vs_gles2/README.MD) | The graphics-API generation gap between Godot 3's GLES2 backend and Godot 4's renderers |

More detailed Pi deployment docs (OS options, handheld HATs, SSH,
setup checklists) live in the sibling `godot-tetris` repository under
`docs/technical/deploy_targets/raspberry_pi/` and can be copied here
as the Pi port progresses.
