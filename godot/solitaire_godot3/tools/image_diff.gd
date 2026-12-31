extends SceneTree
## Tolerant pixel diff between a baseline dir of PNGs and a captured
## dir of PNGs.
##
##   godot --path . -s res://tools/image_diff.gd -- <baseline_dir> <captured_dir>
##
## Why tolerance: llvmpipe JIT-compiles its rasterizer for the host
## CPU, so the pinned image still renders edge pixels 1-2 levels
## differently across machines with different ISAs (observed: 1-2 px
## of a 2.5MP frame, +/-1 in one channel). Byte-exact git diff
## therefore cannot gate cross-machine. A pixel counts as differing
## when any channel moves more than CHANNEL_EPSILON; a file fails
## past MAX_FRACTION of its pixels, and any channel jump beyond
## CHANNEL_HARD fails immediately (real content change, not drift).
## Missing/extra/mismatched-size files always fail.
##
## Exits 0 when every baseline matches, 1 otherwise. Runs headless:
## Image.load reads raw PNGs, no renderer is needed.

const CHANNEL_EPSILON := 4
const CHANNEL_HARD := 32
const MAX_FRACTION := 0.001

var failures := 0


func _init() -> void:
	var args := OS.get_cmdline_args()
	var sep := args.find("--")
	var positional := []
	for i in range(sep + 1, args.size()):
		positional.append(args[i])
	if sep < 0 or positional.size() != 2:
		printerr("image_diff: expected '-- <baseline_dir> <captured_dir>'")
		quit(1)
		return
	var base_dir: String = positional[0]
	var got_dir: String = positional[1]
	var names := _list_pngs(base_dir)
	if names.empty():
		printerr("image_diff: no *.png under %s" % base_dir)
		quit(1)
		return
	for n in _list_pngs(got_dir):
		if not names.has(n):
			_fail("%s: captured file has no baseline" % n)
	for n in names:
		var got_path := got_dir.plus_file(n)
		if not _file_exists(got_path):
			_fail("%s: baseline file missing from capture" % n)
			continue
		_compare(base_dir.plus_file(n), got_path, n)
	print("image_diff: compared %d file(s), %d failure(s)" % [names.size(), failures])
	quit(1 if failures > 0 else 0)


func _compare(base_path: String, got_path: String, name: String) -> void:
	var base := Image.new()
	var got := Image.new()
	if base.load(base_path) != OK:
		_fail("%s: cannot load baseline %s" % [name, base_path])
		return
	if got.load(got_path) != OK:
		_fail("%s: cannot load capture %s" % [name, got_path])
		return
	if base.get_width() != got.get_width() or base.get_height() != got.get_height():
		_fail("%s: size %dx%d vs %dx%d" % [name, base.get_width(), base.get_height(), got.get_width(), got.get_height()])
		return
	base.convert(Image.FORMAT_RGBA8)
	got.convert(Image.FORMAT_RGBA8)
	var a := base.get_data()
	var b := got.get_data()
	var diff_px := 0
	var worst := 0
	var i := 0
	while i < a.size():
		var delta: int = int(max(max(abs(a[i] - b[i]), abs(a[i + 1] - b[i + 1])), \
			max(abs(a[i + 2] - b[i + 2]), abs(a[i + 3] - b[i + 3]))))
		if delta > CHANNEL_EPSILON:
			diff_px += 1
		worst = int(max(worst, delta))
		i += 4
	if worst > CHANNEL_HARD:
		_fail("%s: channel delta %d > %d (content change, not rasterizer drift)" % [name, worst, CHANNEL_HARD])
		return
	var allowed := int(a.size() / 4 * MAX_FRACTION)
	if diff_px > allowed:
		_fail("%s: %d pixels differ (> %.2f%% of frame)" % [name, diff_px, MAX_FRACTION * 100.0])
	else:
		print("image_diff: %s ok (%d px within epsilon, worst delta %d)" % [name, diff_px, worst])


func _list_pngs(dir_path: String) -> Array:
	var out := []
	var dir := Directory.new()
	if dir.open(dir_path) != OK:
		return out
	dir.list_dir_begin(true, true)
	var name := dir.get_next()
	while name != "":
		if dir.current_is_dir():
			for sub in _list_pngs(dir_path.plus_file(name)):
				out.append(name.plus_file(sub))
		elif name.ends_with(".png"):
			out.append(name)
		name = dir.get_next()
	dir.list_dir_end()
	return out


func _file_exists(path: String) -> bool:
	var f := File.new()
	return f.file_exists(path)


func _fail(msg: String) -> void:
	failures += 1
	printerr("image_diff: FAIL " + msg)
