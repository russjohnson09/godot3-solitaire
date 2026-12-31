extends ScrollContainer
## Drag-to-scroll for a list made of buttons. Godot 3's
## ScrollContainer only starts a drag when the press lands on the
## container itself - a row of Buttons/CheckButtons consumes every
## touch, so on a phone the list can never scroll. `_input` runs
## before `gui_input`, so this steals drags once they pass the
## deadzone and swallows them before any button reacts.
##
## Touch arrives as emulated mouse events (the Godot 3 default), so
## InputEventMouseButton/InputEventMouseMotion cover fingers too.
## Wheel buttons are handled here for the same reason - a Button
## under the cursor would otherwise eat them.

const DRAG_DEADZONE := 24.0
const WHEEL_STEP := 60

var _press_pos := Vector2.ZERO
var _pressed_inside := false
var _dragging := false


func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null:
		if mb.button_index == BUTTON_LEFT:
			if mb.pressed:
				_pressed_inside = get_global_rect().has_point(mb.global_position)
				_press_pos = mb.global_position
				_dragging = false
			else:
				# Swallow the release so the button under the finger
				# does not fire at the end of a scroll.
				if _dragging:
					accept_event()
				_pressed_inside = false
				_dragging = false
			return
		if mb.pressed and get_global_rect().has_point(mb.global_position):
			if mb.button_index == BUTTON_WHEEL_UP:
				scroll_vertical -= WHEEL_STEP
				accept_event()
			elif mb.button_index == BUTTON_WHEEL_DOWN:
				scroll_vertical += WHEEL_STEP
				accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm == null or not _pressed_inside:
		return
	if not _dragging:
		if (mm.global_position - _press_pos).length() < DRAG_DEADZONE:
			return
		_dragging = true
	scroll_vertical -= int(mm.relative.y)
	accept_event()
