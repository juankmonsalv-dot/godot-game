extends SceneTree
## Baked sprites (BakedSprites, issue #216): every sprite a run can show has its PNG in
## assets/textures/baked/ and still matches its design.
## Run: godot --headless --path game -s res://tests/visual/baked_sprites_test.gd
## After changing a design: add `-- --write` to write the PNGs again, then import the project.
## Exits with code 1 if any check fails.

const BackdropArt := preload("res://systems/visual/pixel_backdrop/pixel_backdrop_art.gd")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	BakedSprites.recording = true
	await _draw_everything()
	BakedSprites.recording = false
	if OS.get_cmdline_user_args().has("--write"):
		_write()
	else:
		_compare()
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


## Shows every sprite that goes through PixelBaker, at the sizes of the game.
func _draw_everything() -> void:
	var sizes: Array[float] = [1.0]
	for file: String in _resources("res://data/enemies/affixes"):
		var affix: EnemyAffix = load(file) as EnemyAffix
		if affix != null and not sizes.has(affix.size_multiplier):
			sizes.append(affix.size_multiplier)
	for file: String in _resources("res://data/enemies"):
		var data: EnemyData = load(file) as EnemyData
		if data == null or EnemySprites.has_sprite(data.id):
			continue
		for size: float in sizes:
			PixelShipArt.get_art(ShipDesigns.for_enemy(data.id, data.look), data.radius * size)
	for id: StringName in ShipDesigns.ENEMY_IDS + ShipDesigns.BOSS_IDS + ShipDesigns.PLAYER_IDS:
		if PixelShipArt.needs_bake(id) and not BossSprites.has_sprite(id):
			PixelShipArt.get_art(id, float(ShipDesigns.get_shape(id)["radius"]))
	for id: StringName in ShipDesigns.PLAYER_IDS:
		PixelShipArt.get_art(id, 14.0)  # flight map of the report
		PixelShipArt.get_art(id, 34.0)  # ship selection
		PixelShipArt.get_art(id, ReportHologram.SHIP_RADIUS)  # end-of-run report
		MirrorSkin.get_art(id, 34.0, Color.WHITE)
	for stage: int in [1, 2, 3]:
		var look: Dictionary = BackdropArt.stage_look(stage)
		if look.has("station"):
			BackdropArt.station(look.station)
	MetaInk.meteor_image()
	await _draw_nodes()


## Pieces that build their sprite inside _draw().
func _draw_nodes() -> void:
	var world := Node2D.new()
	root.add_child(world)
	for path: String in ["res://data/bosses/fortress.tres", "res://data/bosses/fortress_elite.tres"]:
		var fortress: FortressData = load(path) as FortressData
		for is_core: bool in [true, false]:
			var turret := FortressTurret.new()
			turret.is_core = is_core
			turret.radius = fortress.core_radius if is_core else fortress.turret_radius
			turret.color = fortress.color
			world.add_child(turret)
			turret.show()  # parts hide until the boss brings them in
	var leech: MotherLeechData = load("res://data/bosses/mother_leech.tres") as MotherLeechData
	for generation: int in leech.phase_thresholds.size() + 1:
		var body := LeechBody.new()
		body.radius = leech.body_radius * sqrt(1.0 / float(1 << generation))
		body.color = leech.color
		body.set_process(false)
		body.set_physics_process(false)
		world.add_child(body)
		body.show()
	world.add_child(RouteBeacon.new())
	world.add_child(ScrapField.new())
	var ship := DistressedShip.new()
	world.add_child(ship)
	world.add_child(Fugitive.new())
	for offended: bool in [false, true]:
		var merchant := Merchant.new()
		merchant.is_offended = offended
		world.add_child(merchant)
	var stats := ProjectileStats.new()
	var bullet: PlayerProjectile = PlayerProjectile.create()
	bullet.setup_with_stats(Vector2.ZERO, Vector2.RIGHT, stats)
	world.add_child(bullet)
	for i: int in 3:
		await process_frame
	world.free()


func _write() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BakedSprites.DIR))
	for file: String in DirAccess.get_files_at(BakedSprites.DIR):
		if file.ends_with(".png") and not BakedSprites.recorded.has(file.get_basename()):
			DirAccess.remove_absolute("%s/%s" % [BakedSprites.DIR, file])
			DirAccess.remove_absolute("%s/%s.import" % [BakedSprites.DIR, file])
	for name: String in BakedSprites.recorded:
		(BakedSprites.recorded[name] as Image).save_png("%s/%s.png" % [BakedSprites.DIR, name])
	print("written: ", BakedSprites.recorded.size())


func _compare() -> void:
	_check(BakedSprites.recorded.size() > 50, "%d baked sprites" % BakedSprites.recorded.size())
	for name: String in BakedSprites.recorded:
		var path: String = "%s/%s.png" % [BakedSprites.DIR, name]
		if not ResourceLoader.exists(path):
			_check(false, "%s has its PNG" % name)
			continue
		var stored: Image = (load(path) as Texture2D).get_image()
		stored.convert(Image.FORMAT_RGBA8)
		if not _same(stored, BakedSprites.recorded[name]):
			_check(false, "%s matches its design" % name)
	_check(_failures == 0, "every PNG exists and matches its design")


## Same picture: the colour under fully transparent pixels does not count.
static func _same(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return false
	var data_a: PackedByteArray = a.get_data()
	var data_b: PackedByteArray = b.get_data()
	for i: int in range(0, data_a.size(), 4):
		if data_a[i + 3] != data_b[i + 3]:
			return false
		if data_a[i + 3] > 0 and data_a.slice(i, i + 3) != data_b.slice(i, i + 3):
			return false
	return true


static func _resources(folder: String) -> PackedStringArray:
	var paths := PackedStringArray()
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			paths.append("%s/%s" % [folder, file])
	return paths
