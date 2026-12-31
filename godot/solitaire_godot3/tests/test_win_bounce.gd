extends SceneTree
## Headless test for the win cascade overlay (klondike/win_bounce.gd):
## fixed-step bouncing, trail accumulation, settle ordering, skip and
## stop. Run:
##   godot3 --path godot/solitaire_godot3 \
##     -s res://tests/test_win_bounce.gd --audio-driver Dummy

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		print("ok - ", label)
	else:
		failures += 1
		print("FAIL - ", label)


func _launches(count: int) -> Array:
	var texture: Texture = load("res://assets/cards/Back01.svg")
	var launches := []
	for i in count:
		launches.append({
			"texture": texture,
			"pos": Vector2(100.0 + i * 30.0, 110.0),
		})
	return launches


func _make_layer() -> Control:
	var packed := load("res://klondike/win_bounce.tscn") as PackedScene
	var layer: Control = packed.instance()
	layer.rect_size = Vector2(1280.0, 800.0)
	root.add_child(layer)
	return layer


func _run() -> void:
	var layer := _make_layer()
	_check(layer != null, "win_bounce.tscn loads")
	if layer == null:
		quit(1)
		return
	_check(not layer.is_playing(), "layer starts idle")

	_check(not layer.begin([], 1), "begin with no launches returns false")
	_check(not layer.is_playing(), "empty begin does not start the cascade")

	var finished := [false]
	layer.connect("finished", self, "_on_finished", [finished])
	_check(layer.begin(_launches(3), 1), "begin with launches returns true")
	_check(layer.is_playing(), "cascade is playing after begin")

	# Manual stepping: the first card leaves a stamp trail, settles on
	# the floor, then the queue keeps launching until it drains.
	layer.advance(5)
	_check(layer._stamps.size() >= 5, "steps accumulate trail stamps")
	layer.advance(2000)
	_check(not layer.is_playing(), "cascade finishes once every card settles")
	_check(finished[0], "finished fires when the queue drains")
	_check(layer._flying == null, "no card left flying at the end")
	var trail_end: int = layer._stamps.size()
	_check(trail_end > 3, "trail keeps more than one stamp per card")

	# Same seed + same step count must paint the same trail.
	var other := _make_layer()
	other.begin(_launches(3), 1)
	other.advance(2000)
	_check(other._stamps.size() == trail_end, "same seed + steps = same trail length")
	var same := true
	for i in min(trail_end, other._stamps.size()):
		if layer._stamps[i]["pos"] != other._stamps[i]["pos"]:
			same = false
	_check(same, "same seed + steps = same trail positions")
	other.free()

	# Skip: a click mid-cascade finishes immediately and stops eating
	# input so the game-over panel's buttons work.
	finished[0] = false
	var skip_layer := _make_layer()
	skip_layer.connect("finished", self, "_on_finished", [finished])
	skip_layer.begin(_launches(3), 1)
	skip_layer.advance(30)
	skip_layer.skip()
	_check(finished[0], "skip fires finished")
	_check(not skip_layer.is_playing(), "skip stops the cascade")
	_check(skip_layer.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"finished layer ignores mouse input")
	skip_layer.free()

	# Stop: a fresh deal hides the layer and clears the trail.
	layer.stop()
	_check(not layer.visible, "stop hides the layer")
	_check(layer._stamps.empty(), "stop clears the trail")
	layer.free()

	if failures == 0:
		print("ok - all win bounce checks passed")
		quit(0)
	else:
		print("FAIL - %d check(s) failed" % failures)
		quit(1)


func _on_finished(flag: Array) -> void:
	flag[0] = true
