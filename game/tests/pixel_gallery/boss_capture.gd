extends SceneTree
## Screenshots of the bosses in pixel art, in the boss sandbox (with the run's camera zoom).
## Run: godot --path game --resolution 1920x1080 -s res://tests/pixel_gallery/boss_capture.gd -- --out=/abs/dir

const SHOTS: Array[int] = [120, 260, 400]

var _frames: int = 0
var _out: String = "user://"


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	change_scene_to_file("res://tests/boss_sandbox/boss_sandbox.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	var sandbox: Node = current_scene
	if sandbox == null:
		return false
	var player: Player = sandbox.get_node("Player")
	player.hp = player.max_hp
	if _frames == 2:
		var camera := Camera2D.new()
		camera.zoom = Vector2.ONE * PixelArt.CAMERA_ZOOM
		sandbox.add_child(camera)
		camera.make_current()
		camera.set_meta(&"capture", true)
	for camera: Node in sandbox.get_children():
		if camera is Camera2D and camera.has_meta(&"capture"):
			var boss: Node2D = _boss(sandbox)
			(camera as Camera2D).global_position = boss.global_position if boss != null else player.global_position
	for i: int in SHOTS.size():
		if i > 0 and _frames == SHOTS[i] - 100:
			sandbox.call(&"_start", i)
		if _frames == SHOTS[i]:
			sandbox.get_viewport().get_texture().get_image().save_png("%s/jefe-%d.png" % [_out, i + 1])
			print("saved boss ", i + 1)
	return _frames > SHOTS[-1] + 2


func _boss(sandbox: Node) -> Node2D:
	for node: Node in sandbox.find_children("*", "", true, false):
		if node is Boss and (node as Boss).visible:
			return node
	return null
