extends SceneTree
## Enemy catalog: draws every enemy in game/data/enemies big, one per cell,
## and writes a PNG plus a JSON with each enemy's cell and stats (to build the
## illustrated catalog). Test-only tool.
## Run: xvfb-run -a godot --path game --resolution 1440x1080 --rendering-driver opengl3
##   -s res://tests/enemy_catalog/enemy_catalog_capture.gd -- --out=/abs/dir

const ENEMIES_DIR: String = "res://data/enemies"
const COLUMNS: int = 8
const CELL: float = 180.0
## Biggest the sprite may look, in screen pixels across.
const TARGET_SIZE: float = 150.0
const BEHAVIORS: PackedStringArray = ["CHASE", "ORBIT", "RANGED", "DASH", "BLINK", "TRACE"]


func _initialize() -> void:
	var out_dir: String = "/tmp/enemy_catalog"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	RenderingServer.set_default_clear_color(Color("#0b0b1e"))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED  # 1 cell = CELL screen pixels
	var list: Array[EnemyData] = []
	for file: String in DirAccess.get_files_at(ENEMIES_DIR):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres"):
			var data: EnemyData = load("%s/%s" % [ENEMIES_DIR, name]) as EnemyData
			if data != null:
				list.append(data)
	var entries: Array = []
	for i: int in list.size():
		var data: EnemyData = list[i]
		var design: StringName = ShipDesigns.for_enemy(data.id, data.look)
		var shape: Dictionary = ShipDesigns.get_shape(design)
		var cell := Vector2(i % COLUMNS, i / COLUMNS) * CELL
		var ship := ShipBody.new()
		ship.design = design
		ship.radius = data.radius
		ship.rotation = -PI * 0.5
		ship.position = cell + Vector2.ONE * CELL * 0.5
		ship.scale = Vector2.ONE * clampf(TARGET_SIZE / (data.radius * 3.0), 1.5, 5.0)
		root.add_child(ship)
		entries.append({
			"id": String(data.id), "name": shape["name"], "theme": String(data.theme),
			"x": cell.x, "y": cell.y, "size": CELL, "health": data.max_health, "speed": data.speed,
			"threat": data.threat, "radius": data.radius, "behavior": BEHAVIORS[data.behavior],
			"color": data.color.to_html(false),
		})
	for n: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join("enemies.png"))
	var json := FileAccess.open(out_dir.path_join("enemies.json"), FileAccess.WRITE)
	json.store_string(JSON.stringify(entries, "  "))
	json.close()
	print("enemy_catalog: %d enemies -> %s" % [list.size(), out_dir])
	quit()
