extends SceneTree
## Every enemy as it looks in a run (sprite, theme ring), zoomed in (2.6, the run camera is 1.67).
## Last row: sniper on a pirate floor (Corsario) and two variants. Test-only tool.
## Run: xvfb-run -a godot --path game --resolution 1600x900 --rendering-driver opengl3
##   -s res://tests/enemy_sprites/enemy_sprites_capture.gd -- --out=/abs/file.png

const COLUMNS: int = 8
const CELL: float = 60.0


func _initialize() -> void:
	var out: String = "/tmp/enemy_sprites.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	RenderingServer.set_default_clear_color(Color("#0b0b1e"))
	var scene: PackedScene = load("res://entities/enemies/enemy.tscn")
	var list: Array = []
	for file: String in DirAccess.get_files_at("res://data/enemies"):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres"):
			list.append([load("res://data/enemies/" + name), null, null])
	var sniper: EnemyData = load("res://data/enemies/sniper.tres")
	list.append([sniper, null, ThemeCatalog.get_theme(&"pirates")])
	list.append([load("res://data/enemies/turret.tres"), load("res://data/enemies/affixes/overcharged.tres"), null])
	list.append([load("res://data/enemies/sweeper.tres"), load("res://data/enemies/affixes/titan.tres"), null])
	var world := Node2D.new()
	root.add_child(world)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * 2.6
	camera.position = Vector2(COLUMNS * CELL * 0.5 - CELL * 0.5, ceilf(list.size() / float(COLUMNS)) * CELL * 0.5 - CELL * 0.5)
	world.add_child(camera)
	await process_frame
	for i: int in list.size():
		var enemy: Enemy = scene.instantiate()
		world.add_child(enemy)
		enemy.activate(list[i][0], null, Vector2(i % COLUMNS, i / COLUMNS) * CELL, null, 1.0, 1.0, 1.0, list[i][1], list[i][2])
		enemy.rotation = -PI * 0.5
		enemy.set_physics_process(false)
		enemy.set_process(false)
	for f: int in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
