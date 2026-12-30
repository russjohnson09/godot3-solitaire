extends Node
## Entry point: hands off to the Klondike board immediately. One
## scene serves every target - board.gd adapts to touch hosts itself
## (touch-scaled UI, safe-area insets, Back-quits-at-top-level on
## Android); the board's "Menu" button and Esc-exit route back here.
##
## Screen-size previews (dev, desktop): set KLONDIKE_WINDOW to a named
## preset or a literal "WxH" before launch -
##   KLONDIKE_WINDOW=gamehat   Pi 3B GAME HAT panel (480x320)
##   KLONDIKE_WINDOW=phone     20:9 phone, landscape (2400x1080)
##   KLONDIKE_WINDOW=1920x800  any size
## Combine with KLONDIKE_TOUCH_UI=1 and KLONDIKE_SAFE_INSETS=l,t,r,b
## (board.gd) for the phone layout and notch insets.

const WINDOW_PRESETS = {
	"gamehat": Vector2(480.0, 320.0),
	"phone": Vector2(2400.0, 1080.0),
	"phone-tall": Vector2(2340.0, 1080.0),
}


func _ready() -> void:
	_apply_window_size()
	get_tree().change_scene_to(load("res://klondike/board.tscn"))


func _apply_window_size() -> void:
	var spec: String = OS.get_environment("KLONDIKE_WINDOW").strip_edges().to_lower()
	if spec.empty():
		return
	if WINDOW_PRESETS.has(spec):
		OS.set_window_size(WINDOW_PRESETS[spec])
		return
	var parts: PoolStringArray = spec.split("x")
	if parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
		OS.set_window_size(Vector2(parts[0].to_float(), parts[1].to_float()))
