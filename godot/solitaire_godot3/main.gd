extends Node
## Entry point: hands off to the Klondike board immediately. One
## scene serves every target - board.gd adapts to touch hosts itself
## (touch-scaled UI, safe-area insets, Back-quits-at-top-level on
## Android); the board's Settings > "Exit" button quits the app
## (there is no game-select menu to route back to).
##
## Screen-size previews (dev, desktop): set KLONDIKE_WINDOW to a named
## preset or a literal "WxH" before launch -
##   KLONDIKE_WINDOW=gamehat   Pi 3B GAME HAT panel (480x320 at 2x)
##   KLONDIKE_WINDOW=phone     Moto G Stylus 5G (2024), landscape
##                             (2400x1080 at 0.5x; the reference phone)
##   KLONDIKE_WINDOW=1920x800  any size, 1:1
## Each preset renders the device's REAL canvas size and lets Godot's
## screen stretch scale it to the window - the layout, fonts included,
## is exactly what the device shows. KLONDIKE_SCALE overrides the
## preset's scale. Combine with KLONDIKE_TOUCH_UI=1 and
## KLONDIKE_SAFE_INSETS=l,t,r,b (board.gd), or run
## scripts/run-at-size.sh which sets all of this.

const WINDOW_PRESETS = {
	# Real canvas size of the device, and a preview scale that makes
	# the desktop window comfortable. Stretch "keep" preserves the
	# ratio, so only scale changes between preview and device.
	"gamehat": {"canvas": Vector2(480.0, 320.0), "scale": 2.0},
	# The reference phone target (see ANDROID.MD): Moto G Stylus 5G
	# (2024), 2400x1080, 20:9. The insets mimic its landscape camera
	# band (left) + gesture bar (bottom). The 105px left inset is the
	# real cutout depth from the "boston" device tree
	# (config_mainBuiltInDisplayCutout is a 100x105px region);
	# bottom 60px ~ the 24dp gesture bar at 2.5 density (ANDROID.MD).
	"phone": {
		"canvas": Vector2(2400.0, 1080.0), "scale": 0.5, "insets": "105,0,0,60"
	},
	"moto-g-stylus": {
		"canvas": Vector2(2400.0, 1080.0), "scale": 0.5, "insets": "105,0,0,60"
	},
	"phone-tall": {"canvas": Vector2(2340.0, 1080.0), "scale": 0.5},
}


func _ready() -> void:
	_apply_window_size()
	get_tree().change_scene_to(load("res://klondike/board.tscn"))


func _apply_window_size() -> void:
	var spec: String = OS.get_environment("KLONDIKE_WINDOW").strip_edges().to_lower()
	if spec.empty():
		return
	var canvas: Vector2 = Vector2.ZERO
	var scale: float = 1.0
	if WINDOW_PRESETS.has(spec):
		canvas = WINDOW_PRESETS[spec]["canvas"]
		scale = WINDOW_PRESETS[spec]["scale"]
		# Preset safe-area insets apply unless the caller overrode them.
		var insets: String = WINDOW_PRESETS[spec].get("insets", "")
		if not insets.empty() and OS.get_environment("KLONDIKE_SAFE_INSETS").empty():
			OS.set_environment("KLONDIKE_SAFE_INSETS", insets)
	else:
		var parts: PoolStringArray = spec.split("x")
		if parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
			canvas = Vector2(parts[0].to_float(), parts[1].to_float())
	var scale_spec: String = OS.get_environment("KLONDIKE_SCALE")
	if not scale_spec.empty() and scale_spec.is_valid_float():
		scale = scale_spec.to_float()
	if canvas == Vector2.ZERO or scale <= 0.0:
		return
	OS.set_window_size(Vector2(canvas.x * scale, canvas.y * scale))
	if scale != 1.0:
		# Viewport stretch renders the scene at the device's real
		# canvas size and blits it scaled - fonts scale too, so the
		# preview is pixel-faithful, not just ratio-faithful.
		get_tree().set_screen_stretch(
			SceneTree.STRETCH_MODE_VIEWPORT, SceneTree.STRETCH_ASPECT_KEEP, canvas
		)
