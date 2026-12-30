//! `solitaire_godot3` GDNative library: the Godot-facing logic node
//! for `godot/solitaire_godot3` in one `.so`/`.dll` — `KlondikeCore`
//! (further solitaire games can register alongside it here as they
//! are ported).
//!
//! Split out of godot-tetris's `board_games_godot3` crate; the class
//! name is unchanged, so the project's `.tscn` `NativeScript`
//! resources only needed their `*.gdnlib` path repointed to
//! `res://solitaire_godot3.gdnlib` — no GDScript changes.

mod klondike;

use gdnative::prelude::*;

fn init(handle: InitHandle) {
    handle.add_class::<klondike::KlondikeCore>();
}

godot_init!(init);
