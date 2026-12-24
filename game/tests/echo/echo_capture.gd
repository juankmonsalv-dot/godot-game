extends SceneTree
## Screenshots of El Eco fighting in the boss sandbox.
## Run: godot --path game --resolution 1920x1080 --fixed-fps 60 -s res://tests/echo/echo_capture.gd -- --out=/abs/dir [--build=laser]

const EVERY: int = 60

var _out: String = "user://"
var _only: String = ""


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--build="):
			_only = arg.trim_prefix("--build=")
	_run.call_deferred()


func _make(ship: StringName, items: Array[StringName]) -> EchoBuild:
	var data: ShipData = load("res://data/ships/%s.tres" % ship) as ShipData
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate() as Player
	root.add_child(player)
	ShipLoadout.apply(data, player)
	for id: StringName in items:
		(load("res://data/items/%s.tres" % id) as ItemData).apply_to(player)
	var build: EchoBuild = EchoBuild.capture(data, player, items)
	player.free()
	return build


func _run() -> void:
	var builds: Dictionary = {
		"fighter": _make(&"fighter", [&"twin_barrel", &"split_prism", &"mitosis", &"rear_guard", &"ricochet"]),
		"tank": _make(&"tank", [&"split_prism", &"minelayer", &"shield_cell", &"heavy_caliber", &"bastion"]),
		"laser": _make(&"laser", [&"beam_emitter", &"split_prism", &"twin_barrel", &"energy_shield"]),
	}
	change_scene_to_file("res://tests/boss_sandbox/boss_sandbox.tscn")
	for i: int in 3:
		await process_frame
	var sandbox: Node = current_scene
	var player: Player = sandbox.get_node("Player")
	var spawner: WaveSpawner = sandbox.get_node("WaveSpawner")
	(sandbox.get_node("Hud/StatusLabel") as Label).hide()
	(sandbox.get_node("Hud/HelpLabel") as Label).hide()
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * PixelArt.CAMERA_ZOOM
	sandbox.add_child(camera)
	camera.make_current()
	player.damage_filters.append(func(_amount: int) -> int: return 0)
	for id: String in builds:
		if _only != "" and id != _only:
			continue
		var wave := WaveData.new()
		wave.boss = EchoVault.make_boss(builds[id])
		player.global_position = Vector2.ZERO
		spawner.start_wave(wave, player)
		await process_frame
		var boss: EchoBoss = spawner.current_boss as EchoBoss
		for frame: int in 600:
			if frame == 240:
				boss.apply_damage(ceili(boss.max_health * 0.4))
			player.global_position += Vector2.from_angle(float(frame) * 0.012) * 1.8
			player.aim_direction = boss.global_position - player.global_position
			if frame % 16 == 0:
				player._shoot()
			camera.global_position = boss.global_position.lerp(player.global_position, 0.5)
			await process_frame
			if frame % EVERY == EVERY - 1:
				root.get_texture().get_image().save_png("%s/%s-%03d.png" % [_out, id, frame + 1])
	quit()
