extends SceneTree
## Screenshots of the real run in pixel art, one per stage, for PRs.
## Run: godot --path game --resolution 1920x1080 -s res://tests/pixel_gallery/run_capture.gd -- --out=/abs/dir
## Optional --edge=dark|light|double picks PixelArt.edge_style (issue #121 comparisons).

const SHOTS: Array[int] = [110, 200, 290]
## Extra shot with route props (beacon, portal, scrap) next to the ship.
const PROPS_SHOT: int = 340

var _frames: int = 0
var _out: String = "user://"
var _srgb := PackedByteArray()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--edge="):
			PixelArt.edge_style = ["dark", "light", "double"].find(arg.trim_prefix("--edge=")) as PixelArt.EdgeStyle
	RunMap.auto_pick = true
	_srgb.resize(256)
	for i: int in 256:
		var c: float = i / 255.0
		var s: float = c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055
		_srgb[i] = clampi(roundi(s * 255.0), 0, 255)
	change_scene_to_file("res://levels/run/run.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	var run: Node = current_scene
	if run == null:
		return false
	if _frames == 5:
		(run.get_node("EventDirector") as EventDirector).event_chance = 0.0
		run.get_node("DecisionDirector").set(&"chance", 0.0)
		pass
	var player: Player = run.get_node("Player")
	player.hp = player.max_hp  # never dies while filming
	if _frames == 30:
		Input.action_press(&"shoot")
	# Sweep the ship in a slow circle and aim around, so the shots show motion and turning.
	var t: float = _frames / 60.0
	player.rotation = t * 1.3
	for i: int in SHOTS.size():
		if _frames == SHOTS[i] - 70:
			var stage: int = i + 1
			(run.get_node("Background") as PixelBackdrop).set_stage(stage)
			NeonGrid.set_stage_all(stage)
			_spawn_around(run, player, i)

		if _frames == SHOTS[i]:
			_save(run, "%s/partida-etapa-%d.png" % [_out, i + 1])
	if _frames == PROPS_SHOT - 30:
		var beacon := RouteBeacon.new()
		beacon.position = player.global_position + Vector2(-260.0, -60.0)
		run.add_child(beacon)
		var portal := RoutePortal.new()
		portal.position = player.global_position + Vector2(240.0, -40.0)
		run.add_child(portal)
		(run.get_node("ScrapField") as ScrapField).drop(player.global_position + Vector2(0.0, 150.0), 12)
	if _frames == PROPS_SHOT:
		_save(run, "%s/partida-piezas.png" % _out)
	return _frames > PROPS_SHOT + 2


## Eight kinds of enemy around the ship (a different eight per stage).
func _spawn_around(run: Node, player: Player, shot: int) -> void:
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var files: PackedStringArray = DirAccess.get_files_at("res://data/enemies")
	var kinds: Array[EnemyData] = []
	for file: String in files:
		if file.ends_with(".tres"):
			var data: Resource = load("res://data/enemies/" + file)
			if data is EnemyData:
				kinds.append(data)
	for k: int in 8:
		var data: EnemyData = kinds[(shot * 8 + k) % kinds.size()]
		var at: Vector2 = player.global_position + Vector2.from_angle(TAU * k / 8.0 + 0.3) * (170.0 + 60.0 * (k % 3))
		spawner.spawn_enemy_at(data, at)


func _save(run: Node, path: String) -> void:
	var image: Image = run.get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	for i: int in data.size():
		if i % 4 != 3:
			data[i] = _srgb[data[i]]
	Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data).save_png(path)
	print("saved ", path)
