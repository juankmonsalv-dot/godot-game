extends SceneTree
## Renders firing GIF frames for builds listed in a spec file (one per line:
## label|id,id,id|note). Needs a display (xvfb). Frames go to <out>/<label>/NNN.png.
## Run: godot --path game --resolution 1280x720 -s res://tests/run/run_sim_render.gd -- --spec=/tmp/spec.txt --out=/tmp/sim_gifs

const GIF_FRAMES: int = 36  # 3 s at 12 fps


func _initialize() -> void:
	var spec: String = "/tmp/spec.txt"
	var out: String = "/tmp/sim_gifs"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--spec="):
			spec = arg.get_slice("=", 1)
		elif arg.begins_with("--out="):
			out = arg.get_slice("=", 1)
	RunMap.auto_pick = true
	_main(spec, out)


func _main(spec: String, out: String) -> void:
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	var item_pool: ItemPool = run.item_pool
	var no_floors: Array[WaveData] = []
	run.floors = no_floors
	root.add_child(run)
	current_scene = run
	await create_timer(1.0).timeout
	var inv: ItemInventory = run.get_node("ItemInventory")
	var by_id: Dictionary = {}
	for it: ItemData in item_pool.items:
		by_id[str(it.id)] = it
	for line: String in FileAccess.get_file_as_string(spec).split("\n", false):
		var parts: PackedStringArray = line.split("|")
		var dir: String = "%s/%s" % [out, parts[0]]
		DirAccess.make_dir_recursive_absolute(dir)
		for id: String in parts[1].split(",", false):
			if by_id.has(id) and not inv.has_item(StringName(id)):
				inv.add_item(by_id[id])
			elif not by_id.has(id):
				push_error("unknown item " + id)
		await create_timer(1.0).timeout
		Input.action_press(&"shoot")
		var size: Vector2 = Vector2(root.get_visible_rect().size)
		for i: int in GIF_FRAMES:
			var ev := InputEventMouseMotion.new()
			var a: float = float(i) / float(GIF_FRAMES) * TAU
			ev.position = size * 0.5 + Vector2(cos(a), sin(a)) * 350.0
			ev.global_position = ev.position
			Input.parse_input_event(ev)
			await create_timer(1.0 / 12.0).timeout
			var img: Image = root.get_viewport().get_texture().get_image()
			img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			img.save_png("%s/%03d.png" % [dir, i])
		Input.action_release(&"shoot")
		# The next build of the same run only adds items; a new run needs a restart.
	quit(0)
