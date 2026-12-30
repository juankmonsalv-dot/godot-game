extends SceneTree
## Screenshots of the 2026-12 bosses fighting in the boss sandbox, one per attack.
## Run: godot --path game --resolution 1920x1080 --fixed-fps 60 -s res://tests/pixel_gallery/new_boss_capture.gd -- --out=/abs/dir [--boss=corsair]

## Index in the sandbox of each boss.
const BOSSES: Dictionary = {&"forge": 2, &"corsair": 3, &"oracle": 4, &"mirror": 5, &"singular": 7,
		&"dredger": 8, &"borer": 9, &"ringmaster": 10, &"medusa": 11, &"midnight": 12, &"orbital": 13, &"king": 14, &"source": 15}
## Phase each shot is taken in and the frames to wait after getting there.
const SHOTS: Array[Vector2i] = [Vector2i(0, 170), Vector2i(1, 330), Vector2i(2, 420)]

var _out: String = "user://"
var _only: StringName = &""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--boss="):
			_only = StringName(arg.trim_prefix("--boss="))
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://tests/boss_sandbox/boss_sandbox.tscn")
	await _frames(3)
	var sandbox: Node = current_scene
	var player: Player = sandbox.get_node("Player")
	var spawner: WaveSpawner = sandbox.get_node("WaveSpawner")
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * PixelArt.CAMERA_ZOOM
	sandbox.add_child(camera)
	camera.make_current()
	player.damage_filters.append(func(_amount: int) -> int: return 0)
	for id: StringName in BOSSES:
		if _only != &"" and id != _only:
			continue
		sandbox.call(&"_start", BOSSES[id])
		var frame: int = 0
		for shot: Vector2i in SHOTS:
			var boss: Boss = spawner.current_boss
			while boss.phase < shot.x:
				boss.apply_damage(ceili(boss.max_health * 0.05))
				await _frames(1)
			for i: int in shot.y:
				frame += 1
				# Flies in slow curves and shoots at the boss.
				var drift := Vector2.from_angle(float(frame) * 0.012) * 1.6
				player.global_position = (player.global_position + drift).limit_length(900.0)
				player.aim_direction = boss.global_position - player.global_position
				if frame % 14 == 0:
					player._shoot()
				camera.global_position = boss.global_position.lerp(player.global_position, 0.5)
				await process_frame
				if i % 45 == 44:
					var image: Image = root.get_texture().get_image()
					image.save_png("%s/%s-f%d-%03d.png" % [_out, id, shot.x + 1, i + 1])
	quit()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame
