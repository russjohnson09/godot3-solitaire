extends Node
## Klondike screenshot capture harness (tools/capture_klondike_screenshots.tscn).
##
## This scene is a test/tooling scene, not part of the game: it
## instances the real klondike scene (res://klondike/board.tscn),
## drives its KlondikeCore node through a deterministic seeded
## sequence, waits for layout + rendering to settle, and saves the
## root viewport as PNGs. Run it locally -- do not open it as
## the game:
##
##   xvfb-run -a -s "-screen 0 1480x1000x24" godot \
##       --audio-driver Dummy \
##       --resolution 1280x800 --path godot/solitaire_godot3 \
##       tools/capture_klondike_screenshots.tscn
##
## Screens captured, in order (fixed seed, no network):
##   01-new-game.png    -- fresh deal of seed KLONDIKE_SCREENSHOT_SEED
##                          (default 1): stock/waste, empty
##                          foundations, seven tableau piles
##   02-settings.png    -- the settings overlay over the fresh deal;
##                          the controls column scrolls when it
##                          outgrows the screen (touch fonts)
##   03-card-back.png   -- the card-back preview popup opened from
##                          the settings row
##   04-settings-scrolled.png
##                       -- the settings overlay scrolled to the
##                          bottom; proves the ScrollContainer
##                          actually scrolls (the last option must
##                          be visible)
##   05-in-progress.png -- after three stock draws, with the waste
##                          top card picked (selection highlight)
##   06-auto-check.png  -- the open endgame with the menu column's
##                          fourth button offered
##                          (debug_one_move_from_auto_finish() plus
##                          the last waste placement)
##   07-win-bounce.png  -- a fixed-step slice of the bouncing-cards
##                          win celebration (manual stepping keeps
##                          the trails deterministic)
##   08-game-over.png   -- the win overlay after skipping the rest
##                          of the cascade
##
## Needs a real renderer: under --headless the dummy driver returns
## empty viewport images, so captures must run under Xvfb (or a real
## display). Do not add --rendering-driver: a driver the binary lacks
## makes Godot demote the positional scene arg to a plain project run.
##
## Configuration via environment variables,
## or equivalently user args after "--" on the godot command line:
##   KLONDIKE_SCREENSHOT_SIZE=1280x800   window/viewport size in
##                                     pixels (default: the
##                                     project.godot window size)
##   KLONDIKE_SCREENSHOT_DIR=res://screenshots/klondike
##                                     output directory (res:// or
##                                     an absolute path inside the
##                                     project)
##   KLONDIKE_SCREENSHOT_SEED=1          deal seed (default 1)
## Env vars are primary because Godot may not deliver user
## args when a scene is passed positionally (see
## _parse_user_args).

const BOARD_SCENE = "res://klondike/board.tscn"
const DEFAULT_SIZE = Vector2(1280, 800)
const DEFAULT_DIR = "res://screenshots/klondike"
const DEFAULT_SEED = 1

var target_size: Vector2 = DEFAULT_SIZE
var output_dir: String = DEFAULT_DIR
var output_dir_abs: String = ""
## Path actually passed to Image.save_png(). Always a res://
## (or user://) path inside the project: save_png() to a bare
## absolute path outside the project is not reliable from a
## running game (observed on Linux: the save reported success
## but no file appeared at that OS path).
var save_dir: String = DEFAULT_DIR
var deal_seed: int = DEFAULT_SEED
var failures: int = 0


func _ready() -> void:
	_parse_user_args()
	_resolve_output_dirs()
	# Best effort: request the window size here too, so the
	# capture is the right size even if --resolution was forgotten.
	OS.window_size = target_size
	_run()


func _resolve_output_dirs() -> void:
	var project_root_abs := ProjectSettings.globalize_path("res://").trim_suffix("/")
	if output_dir.begins_with("res://") or output_dir.begins_with("user://"):
		save_dir = output_dir
	elif output_dir.is_abs_path() and output_dir.begins_with(project_root_abs + "/"):
		save_dir = "res://" + output_dir.trim_prefix(project_root_abs + "/")
	elif output_dir.is_abs_path():
		# Outside the project: try it as-is and let _capture's
		# file_exists check report honestly if it did not land.
		save_dir = output_dir
	else:
		save_dir = "res://" + output_dir
	output_dir_abs = ProjectSettings.globalize_path(save_dir) \
		if save_dir.begins_with("res://") or save_dir.begins_with("user://") \
		else save_dir


func _parse_user_args() -> void:
	# Primary mechanism: KLONDIKE_SCREENSHOT_* env vars.
	# User args after "--" are
	# also accepted below, but depending on argument placement
	# Godot may not deliver them at all when a scene is given
	# positionally, so do not rely on them alone.
	var env_size := OS.get_environment("KLONDIKE_SCREENSHOT_SIZE")
	if env_size != "":
		var env_parts := env_size.split("x")
		if env_parts.size() == 2 and env_parts[0].is_valid_integer() and env_parts[1].is_valid_integer():
			target_size = Vector2(int(env_parts[0]), int(env_parts[1]))
	var env_dir := OS.get_environment("KLONDIKE_SCREENSHOT_DIR")
	if env_dir != "":
		output_dir = env_dir
	var env_seed := OS.get_environment("KLONDIKE_SCREENSHOT_SEED")
	if env_seed.is_valid_integer():
		deal_seed = int(env_seed)
	# Godot 3 has no get_cmdline_user_args(); get_cmdline_args()
	# returns engine args too, so only the screenshot-* prefixes are
	# honoured below.
	print("capture_klondike_screenshots: cmdline_args=%s env_size=%s env_dir=%s env_seed=%s" % [
		OS.get_cmdline_args(),
		OS.get_environment("KLONDIKE_SCREENSHOT_SIZE"),
		OS.get_environment("KLONDIKE_SCREENSHOT_DIR"),
		OS.get_environment("KLONDIKE_SCREENSHOT_SEED")])
	for raw_arg in OS.get_cmdline_args():
		var arg := str(raw_arg).lstrip("-")
		if arg.begins_with("screenshot-size="):
			var parts := arg.trim_prefix("screenshot-size=").split("x")
			if parts.size() == 2 and parts[0].is_valid_integer() and parts[1].is_valid_integer():
				target_size = Vector2(int(parts[0]), int(parts[1]))
		elif arg.begins_with("screenshot-dir="):
			output_dir = arg.trim_prefix("screenshot-dir=")
		elif arg.begins_with("screenshot-seed="):
			var seed_text := arg.trim_prefix("screenshot-seed=")
			if seed_text.is_valid_integer():
				deal_seed = int(seed_text)


func _run() -> void:
	var dir := Directory.new()
	var open_err := OK
	if not dir.dir_exists(output_dir_abs):
		open_err = dir.make_dir_recursive(output_dir_abs)
	if open_err != OK:
		push_error("capture_klondike_screenshots: cannot create %s (err %d)" % [output_dir_abs, open_err])
		get_tree().quit(1)
		return

	var board: Node = (load(BOARD_SCENE) as PackedScene).instance()
	add_child(board)
	yield(_settle(), "completed")
	print("capture_klondike_screenshots: window=%s logical_viewport=%s -> %s" % [
		OS.window_size, get_viewport().get_visible_rect().size, output_dir_abs])

	var core: Node = board.get_node_or_null("KlondikeCore")
	if core == null or core.get_script() == null:
		push_error("capture_klondike_screenshots: KlondikeCore missing - build godot/solitaire_godot3/rust first (./build.sh)..")
		get_tree().quit(1)
		return

	# 01: fresh deterministic deal (board._ready dealt seed 0;
	# redeal with the configured seed so the shot is stable even
	# if the default deal changes).
	core.new_game(deal_seed)
	yield(_settle(), "completed")
	_capture("01-new-game.png")

	# 02: the settings overlay over the fresh deal. The controls
	# column sits in a ScrollContainer so grown touch fonts (the
	# phone target) keep every option reachable; this shot is the
	# regression check for that.
	var settings_button: Button = board.get_node(
		"VBox/BoardArea/MenuColumn/SettingsButton")
	settings_button.emit_signal("pressed")
	yield(_settle(), "completed")
	_capture("02-settings.png")

	# 03: the card-back picker over the settings panel - the grid of
	# TextureButton previews built from CARD_BACKS, with every back
	# but the current one dimmed.
	var card_back_button: Button = board.get_node(
		"SettingsPanel/Scroll/Center/Panel/VBox/CardBackButton")
	card_back_button.emit_signal("pressed")
	yield(_settle(), "completed")
	_capture("03-card-back.png")
	var close_back_button: Button = board.get_node(
		"CardBackPanel/Center/Panel/VBox/CloseButton")
	close_back_button.emit_signal("pressed")
	yield(_settle(), "completed")

	# 04: same overlay scrolled to the bottom. Scrolling the
	# ScrollContainer directly (rather than simulating wheel/drag
	# input) keeps the check deterministic; if the container cannot
	# scroll, scroll_vertical stays 0 and the shot is identical to
	# 02, which is itself the failure signal on the phone target.
	var scroll: ScrollContainer = board.get_node("SettingsPanel/Scroll")
	var vbox: Control = board.get_node("SettingsPanel/Scroll/Center/Panel/VBox")
	scroll.scroll_vertical = int(vbox.rect_size.y)
	yield(_settle(), "completed")
	_capture("04-settings-scrolled.png")
	var close_button: Button = board.get_node(
		"SettingsPanel/Scroll/Center/Panel/VBox/CloseButton")
	close_button.emit_signal("pressed")
	yield(_settle(), "completed")

	# 05: a few stock draws, then pick the waste top card so the
	# shot shows the waste fan plus the selection highlight --
	# the most layout-sensitive elements after the tableau.
	for i in range(3):
		core.click_stock()
	core.pick_waste()
	yield(_settle(), "completed")
	_capture("05-in-progress.png")

	# 06: the Auto check offer. The debug endgame leaves one waste
	# card to place; dropping it on the tableau opens the endgame so
	# the menu column shows its fourth button.
	core.debug_one_move_from_auto_finish()
	core.pick_waste()
	core.drop_on_tableau(0)
	yield(_settle(), "completed")
	_capture("06-auto-check.png")

	# 07: the win celebration. Pressing the offered Auto check sweeps
	# every card to the foundations and fires game_over; the board
	# answers with the bouncing-cards cascade. Setting manual before
	# pressing freezes wall-clock stepping, then advance() produces a
	# deterministic mid-cascade frame (same seed + same step count =
	# same trails).
	var bounce: Control = board.get_node("WinBounce")
	bounce.manual = true
	var auto_button: Button = board.get_node(
		"VBox/BoardArea/MenuColumn/AutoCheckButton")
	auto_button.emit_signal("pressed")
	# The board defers the cascade start to idle time (it re-enters
	# the core to read the foundations), so settle first to let
	# begin() run, then advance the deterministic slice.
	yield(_settle(), "completed")
	bounce.advance(300)
	yield(_settle(), "completed")
	_capture("07-win-bounce.png")

	# 08: skipping the rest of the cascade reveals the win overlay
	# with the accumulated trail still painted behind it.
	bounce.skip()
	yield(_settle(), "completed")
	_capture("08-game-over.png")

	if failures > 0:
		push_error("capture_klondike_screenshots: %d capture(s) failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Let layout settle and a rendered frame be available to read
## back (reading the viewport in the frame a change was made in can
## return the previous frame). Godot 3 note: VisualServer's
## frame_post_draw signal does not reliably fire under a scripted
## run, so plain idle frames are the settle mechanism here.
func _settle(frames: int = 6) -> void:
	for i in range(frames):
		yield(get_tree(), "idle_frame")


func _mark(stage: String) -> void:
	# Windows GUI godot drops stdout - progress goes to a file so a
	# hung capture still says where it stopped.
	var f := File.new()
	f.open("user://capture-progress.log", File.WRITE_READ)
	f.seek_end()
	f.store_line(stage)
	f.close()


func _capture(file_name: String) -> void:
	_mark("capture %s: get_data" % file_name)
	var image: Image = get_viewport().get_texture().get_data()
	if image == null or image.is_empty():
		push_error("capture_klondike_screenshots: empty viewport image for %s" % file_name)
		failures += 1
		return
	# GLES readback is bottom-up; flip so the PNG matches the window.
	image.flip_y()
	var path: String = save_dir.plus_file(file_name)
	var err := image.save_png(path)
	if err != OK or not _file_exists(path):
		push_error("capture_klondike_screenshots: save_png(%s) failed (err %d)" % [path, err])
		failures += 1
		return
	print("capture_klondike_screenshots: saved %s (%dx%d)" % [file_name, image.get_width(), image.get_height()])
	_mark("capture %s: saved" % file_name)


func _file_exists(path: String) -> bool:
	var f := File.new()
	return f.file_exists(path)
