extends SceneTree
## Rasterize an imported SVG to a PNG at its imported resolution.
##
##   godot --path . -s res://tools/svg_to_png.gd --audio-driver Dummy -- \
##       res://assets/icons/app_icon_card.svg res://assets/icons/app_icon_card.png
##
## The output resolution comes from `svg/scale` in the source's
## `.import` file - the .import/ cache must be populated first
## (see import.sh / the editor scan step in capture-screenshots.sh).
## No viewport readback is involved, so this runs headless (-s).

func _init() -> void:
	var args := OS.get_cmdline_args()
	var sep := args.find("--")
	var positional := []
	for i in range(sep + 1, args.size()):
		positional.append(args[i])
	if sep < 0 or positional.size() != 2:
		printerr("svg_to_png: expected '-- <src.svg> <dst.png>'")
		quit(1)
		return
	var tex: Texture = load(positional[0])
	if tex == null:
		printerr("svg_to_png: cannot load %s" % positional[0])
		quit(1)
		return
	var image: Image = tex.get_data()
	var err := image.save_png(positional[1])
	if err != OK:
		printerr("svg_to_png: save_png failed (err %d)" % err)
		quit(1)
		return
	print("svg_to_png: %s -> %s (%dx%d)" % [positional[0], positional[1], image.get_width(), image.get_height()])
	quit(0)
