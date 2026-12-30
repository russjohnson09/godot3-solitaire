extends SceneTree
## Headless test for the main.tscn launcher: on a non-Android host it
## must hand off to klondike/board.tscn, which then deals a game.
## Run:
##   godot3 --path godot/solitaire_godot3 \
##     -s res://tests/test_main_launcher.gd --audio-driver Dummy

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		print("ok - ", label)
	else:
		failures += 1
		print("FAIL - ", label)


func _run() -> void:
	var packed := load("res://main.tscn") as PackedScene
	_check(packed != null, "main.tscn loads")
	if packed == null:
		quit(1)
		return
	root.add_child(packed.instance())

	# The launcher changes scene in _ready; give the deferred
	# change_scene_to a few frames to swap current_scene.
	for i in range(10):
		yield(self, "idle_frame")

	var expected := "res://klondike/board.tscn"
	if OS.get_name() == "Android":
		expected = "res://klondike/board_android.tscn"
	_check(current_scene != null, "launcher produced a current scene")
	if current_scene != null:
		_check(current_scene.filename == expected,
			"current scene is %s (got %s)" % [expected, current_scene.filename])
		var core: Node = current_scene.get_node_or_null("KlondikeCore")
		_check(core != null, "launched board has KlondikeCore")
		if core != null:
			_check(int(core.stock_count()) == 24, "launched board dealt a game")

	if failures == 0:
		print("ok - all launcher checks passed")
		quit(0)
	else:
		print("FAIL - %d check(s) failed" % failures)
		quit(1)
