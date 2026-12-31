tool
extends Control
## Win celebration overlay: the classic Windows Solitaire
## bouncing-cards cascade (see TODO "Win animation" and the
## reference at https://zeke.sikelianos.com/solitaire/).
##
## Cards launch one at a time from the foundation piles with a fixed
## upward kick and a random sideways drift, fall under gravity, and
## bounce off the floor and walls losing energy each impact until
## they settle - then the next card launches. The signature trails
## are emulated the way the original produced them: the previous
## card positions are simply never erased. Since Godot canvases
## always clear, `_draw()` re-paints every recorded position
## (`_stamps`) each frame instead.
##
## The simulation steps on a fixed timestep (STEP) - `_process`
## feeds real time through an accumulator, and the screenshot
## capture can call advance() with manual=true for a deterministic
## slice of the animation (same seed + same steps = same pixels).
## Clicking/tapping the overlay skips to the game-over panel; the
## board wires `finished` to show it.

signal finished

## Fixed simulation step - real-time and advance() share it so a
## captured frame is reproducible.
const STEP := 1.0 / 60.0
const GRAVITY := 2400.0
## Energy kept by a bounce, matching the original's ~0.85.
const RESTITUTION := 0.85
## A floor bounce slower than this looks settled (last hop ~13px).
const REST_SPEED := 250.0
## Steps (1/60s each) a card may fly before it freezes where it is -
## keeps the full 52-card cascade near a minute of wall time.
const MAX_CARD_STEPS := 150
const LAUNCH_VX_MIN := 140.0
const LAUNCH_VX_SPREAD := 160.0
const LAUNCH_VY_MIN := 620.0
const LAUNCH_VY_SPREAD := 300.0

## Card draw size in board coordinates - pushed by the board from
## its layout so the flying cards match the piles.
var card_size := Vector2(72.0, 100.8)
## When true, `_process` never steps the sim - advance() drives it.
## The capture sets this before triggering a win so no wall-clock
## frames leak into the deterministic shot.
var manual := false

var _queue: Array = []
var _flying = null
var _stamps: Array = []
var _rng := RandomNumberGenerator.new()
var _accum := 0.0
var _playing := false


## Queue the launch sequence and start the cascade. `launches` is a
## list of {"texture": Texture, "pos": Vector2} dictionaries (pos in
## this control's coordinates). Returns false when there is nothing
## to animate so the board can show the game-over panel directly.
func begin(launches: Array, seed_value: int) -> bool:
	if launches.empty():
		return false
	_queue = launches.duplicate()
	_flying = null
	_stamps.clear()
	_rng.seed = seed_value
	_accum = 0.0
	_playing = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	update()
	return true


func is_playing() -> bool:
	return _playing


## Stop the cascade and report completion (click-to-skip path).
func skip() -> void:
	if _playing:
		_finish()


## Full reset for a new deal - clears the trail too, unlike skip()
## which leaves it painted behind the game-over panel.
func stop() -> void:
	_playing = false
	_queue.clear()
	_flying = null
	_stamps.clear()
	_accum = 0.0
	visible = false
	update()


## Deterministic stepping for the screenshot capture: manual mode
## plus a fixed number of fixed-length steps.
func advance(steps: int) -> void:
	manual = true
	for i in steps:
		_step(STEP)
	update()


func _process(delta: float) -> void:
	if Engine.editor_hint or not _playing or manual:
		return
	_accum = min(_accum + delta, STEP * 8.0)
	while _accum >= STEP:
		_accum -= STEP
		_step(STEP)
	update()


func _step(dt: float) -> void:
	if _flying == null:
		if _queue.empty():
			_finish()
			return
		var launch: Dictionary = _queue.pop_front()
		var drift: float = LAUNCH_VX_MIN + _rng.randf() * LAUNCH_VX_SPREAD
		if _rng.randf() < 0.5:
			drift = -drift
		_flying = {
			"texture": launch["texture"],
			"pos": launch["pos"],
			"vel": Vector2(drift, -(LAUNCH_VY_MIN + _rng.randf() * LAUNCH_VY_SPREAD)),
			"age": 0,
		}
	# Every step leaves a permanent stamp - this is what builds the
	# trail ribbons (the original never cleared its framebuffer).
	_stamps.append({"texture": _flying["texture"], "pos": _flying["pos"]})
	var flying: Dictionary = _flying
	var vel: Vector2 = flying["vel"]
	var pos: Vector2 = flying["pos"]
	vel.y += GRAVITY * dt
	pos += vel * dt
	flying["age"] = int(flying["age"]) + 1
	if int(flying["age"]) >= MAX_CARD_STEPS:
		_settle(flying, pos)
		return
	var floor_y: float = max(rect_size.y - card_size.y, 0.0)
	var right_x: float = max(rect_size.x - card_size.x, 0.0)
	if pos.x < 0.0:
		pos.x = 0.0
		vel.x = -vel.x * RESTITUTION
	elif pos.x > right_x:
		pos.x = right_x
		vel.x = -vel.x * RESTITUTION
	if pos.y < 0.0:
		pos.y = 0.0
		vel.y = -vel.y * RESTITUTION
	elif pos.y >= floor_y:
		pos.y = floor_y
		vel.y = -vel.y * RESTITUTION
		if abs(vel.y) < REST_SPEED:
			_settle(flying, pos)
			return
	flying["vel"] = vel
	flying["pos"] = pos


## Rest the flying card where it lies and release the next launch.
func _settle(flying: Dictionary, pos: Vector2) -> void:
	_stamps.append({"texture": flying["texture"], "pos": pos})
	_flying = null


func _finish() -> void:
	_playing = false
	# Stay visible (trails persist under the dim game-over panel) but
	# stop eating clicks so the panel's buttons work.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	update()
	emit_signal("finished")


func _gui_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventMouseButton and event.pressed:
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
	if pressed:
		skip()
		accept_event()


func _draw() -> void:
	if Engine.editor_hint:
		_draw_editor_preview()
		return
	for stamp in _stamps:
		_draw_card(stamp["texture"], stamp["pos"])
	if _flying != null:
		_draw_card(_flying["texture"], _flying["pos"])


## Textures rasterize larger than the on-board card (svg/scale in
## the .import sidecars), so scale the draw down to card_size.
func _draw_card(texture: Texture, pos: Vector2) -> void:
	if texture == null:
		return
	var tex_size: Vector2 = texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var scale := Vector2(card_size.x / tex_size.x, card_size.y / tex_size.y)
	draw_set_transform(pos, 0.0, scale)
	draw_texture(texture, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Static preview for the editor (the scene ships visible=false, so
## this only appears if the node is made visible in the inspector).
func _draw_editor_preview() -> void:
	var back: Texture = load("res://assets/cards/Back01.svg")
	if back == null:
		return
	for i in 4:
		_draw_card(back, Vector2(40.0 + i * 90.0, 60.0 + i * 30.0))
