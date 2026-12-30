extends Node
## Entry point: picks the Klondike board variant for the host OS and
## hands off immediately. Android gets board_android.tscn (touch-first
## layout), everything else gets board.tscn; the board's "Menu" button
## and Esc-exit route back here so a touch host stays on the touch
## variant after leaving a game.


func _ready() -> void:
	if OS.get_name() == "Android":
		get_tree().change_scene_to(load("res://klondike/board_android.tscn"))
	else:
		get_tree().change_scene_to(load("res://klondike/board.tscn"))
