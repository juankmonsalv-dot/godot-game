extends SceneTree
## Screenshots of event pieces in pixel art (asteroids, hunt, merchant, ship in distress, meteors),
## each in its sandbox with the real run. One sandbox per launch (pick with --shot=N, 0-4).
## Run: godot --path game --resolution 1920x1080 -s res://tests/pixel_gallery/event_capture.gd -- --shot=0 --out=/abs/dir

const SHOTS: Array = [
	["res://tests/exploration_sandbox/exploration_sandbox.tscn", "event_index", 1, "asteroides"],
	["res://tests/exploration_sandbox/exploration_sandbox.tscn", "event_index", 3, "fugitivo"],
	["res://tests/objective_events_sandbox/objective_events_sandbox.tscn", "start_event", "merchant", "mercader"],
	["res://tests/objective_events_sandbox/objective_events_sandbox.tscn", "start_event", "distress", "nave-en-apuros"],
	["res://tests/events_sandbox/events_sandbox.tscn", "start_event", "meteor_shower", "meteoritos"],
]
const WAIT: int = 240

var _frames: int = 0
var _out: String = "user://"
var _shot: int = 0
var _srgb := PackedByteArray()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--shot="):
			_shot = int(arg.trim_prefix("--shot="))
	RunMap.auto_pick = true
	_srgb.resize(256)
	for i: int in 256:
		var c: float = i / 255.0
		var s: float = c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055
		_srgb[i] = clampi(roundi(s * 255.0), 0, 255)
	var entry: Array = SHOTS[_shot]
	var scene: Node = (load(entry[0]) as PackedScene).instantiate()
	scene.set(entry[1], entry[2])
	root.add_child.call_deferred(scene)
	current_scene = scene


func _process(_delta: float) -> bool:
	_frames += 1
	for player: Node in root.find_children("Player", "", true, false):
		if player is Player:
			(player as Player).hp = (player as Player).max_hp
	if _frames == WAIT:
		var image: Image = root.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var data: PackedByteArray = image.get_data()
		for i: int in data.size():
			if i % 4 != 3:
				data[i] = _srgb[data[i]]
		var path: String = "%s/evento-%s.png" % [_out, SHOTS[_shot][3]]
		Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data).save_png(path)
		print("saved ", path)
	return _frames > WAIT
