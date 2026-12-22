extends SceneTree
## Screenshots of the main menu map for PRs: Play focused, then Test focused.
## Run: godot --path game --resolution 1600x900 -s res://tests/main_menu/menu_capture.gd -- --out=/abs/dir

const SHOTS: Array[float] = [2.0, 4.0]

var _time: float = 0.0
var _shot: int = 0
var _out: String = "user://"
var _srgb := PackedByteArray()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		if arg.begins_with("--look="):
			# By name: MenuMap cannot be typed here (it would load before the autoloads).
			load("res://ui/menus/main_menu/menu_map.gd").set(&"look", int(arg.trim_prefix("--look=")))
	_srgb.resize(256)
	for i: int in 256:
		var c: float = i / 255.0
		var s: float = c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055
		_srgb[i] = clampi(roundi(s * 255.0), 0, 255)
	change_scene_to_file("res://ui/menus/main_menu/main_menu.tscn")


func _process(delta: float) -> bool:
	_time += delta
	var menu: Node = current_scene
	if menu == null or _shot >= SHOTS.size() or _time < SHOTS[_shot]:
		return false
	_save(menu, "%s/menu-%d.png" % [_out, _shot + 1])
	_shot += 1
	if _shot == 1:
		(menu.find_child("TestButton", true, false) as Button).grab_focus()
	if _shot >= SHOTS.size():
		quit(0)
		return true
	return false


func _save(scene: Node, path: String) -> void:
	var image: Image = scene.get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	for i: int in data.size():
		if i % 4 != 3:
			data[i] = _srgb[data[i]]
	Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data).save_png(path)
	print("saved ", path)
