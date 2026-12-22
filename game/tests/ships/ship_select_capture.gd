extends SceneTree
## Screenshots of the ship selection for PRs: the first ship, then ship number --ship (0-based).
## Run: godot --path game --resolution 1920x1080 -s res://tests/ships/ship_select_capture.gd -- --out=/abs/dir --ship=2

const SHOTS: Array[float] = [2.0, 4.0]

var _time: float = 0.0
var _shot: int = 0
var _out: String = "user://"
var _ship: int = 2


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		if arg.begins_with("--ship="):
			_ship = int(arg.trim_prefix("--ship="))
	change_scene_to_file("res://ui/menus/ship_select/ship_select.tscn")


func _process(delta: float) -> bool:
	_time += delta
	if current_scene == null or _shot >= SHOTS.size() or _time < SHOTS[_shot]:
		return false
	var image: Image = current_scene.get_viewport().get_texture().get_image()
	_to_srgb(image)
	image.save_png("%s/ship-%d.png" % [_out, _shot + 1])
	print("saved ", _shot + 1)
	_shot += 1
	if _shot == 1:
		(current_scene.call(&"get_ship_buttons")[_ship] as Button).grab_focus()
	if _shot >= SHOTS.size():
		quit(0)
		return true
	return false


## The root viewport is HDR: its picture comes in linear colour.
func _to_srgb(image: Image) -> void:
	image.convert(Image.FORMAT_RGBA8)
	var table := PackedByteArray()
	table.resize(256)
	for i: int in 256:
		var c: float = i / 255.0
		table[i] = clampi(roundi((c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055) * 255.0), 0, 255)
	var data: PackedByteArray = image.get_data()
	for i: int in data.size():
		if i % 4 != 3:
			data[i] = table[data[i]]
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)
