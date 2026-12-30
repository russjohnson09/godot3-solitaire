extends SceneTree
## Headless test for the Klondike sound player: play_place() picks a
## stream from the shared CC0 card foley set. Run:
##   godot3 --path godot/solitaire_godot3 \
##     -s res://tests/test_sound_players.gd --audio-driver Dummy

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		print("ok - ", label)
	else:
		failures += 1
		print("FAIL - ", label)


func _instantiate(path: String) -> Node:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var node := packed.instance()
	root.add_child(node)
	return node


func _run() -> void:
	yield(_test_place_player("res://klondike/sound_player.tscn", "klondike"), "completed")

	if failures == 0:
		print("ok - all sound player checks passed")
		quit(0)
	else:
		print("FAIL - %d check(s) failed" % failures)
		quit(1)


func _test_place_player(path: String, label: String) -> void:
	var sp := _instantiate(path)
	_check(sp != null, "%s sound_player.tscn loads" % label)
	if sp == null:
		return
	yield(self, "idle_frame")
	yield(self, "idle_frame")

	sp.play_place()
	var stream = sp.place_player.stream
	_check(stream != null, "%s play_place assigns a stream" % label)
	_check(stream is AudioStreamSample, "%s stream is a pre-generated WAV" % label)
	_check(sp.place_player.playing, "%s play_place starts playback" % label)
	# Repeat calls keep picking from the preloaded variant set.
	var in_set := false
	for s in sp.PLACE_SOUNDS:
		if stream == s:
			in_set = true
	_check(in_set, "%s stream comes from PLACE_SOUNDS" % label)
	sp.queue_free()
