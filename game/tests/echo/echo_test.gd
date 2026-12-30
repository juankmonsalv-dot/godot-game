extends SceneTree
## Automatic checks for El Eco: the build saved when a run is won, the boss made
## from it (its limits, its items, its ability) and the loot it leaves.
## Run: godot --headless --path game -s res://tests/echo/echo_test.gd
## Exits with code 1 if any check fails.

const PROFILE_PATH: String = "user://echo_test.json"
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)

var _failures: int = 0
var _profile: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_profile = root.get_node(^"Profile")
	_clean()
	_profile.file_path = PROFILE_PATH
	_profile.show_notices = false
	_profile.load_profile()
	_test_build_survives_the_profile()
	_test_vault()
	_test_strength()
	await _test_every_ship_fights()
	await _test_bullet_items()
	await _test_limits()
	await _test_laser()
	await _test_shield()
	await _test_threat_attack()
	await _test_run()
	_clean()
	print("Echo: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _clean() -> void:
	for path: String in [PROFILE_PATH, PROFILE_PATH + ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _until(condition: Callable, max_seconds: float) -> bool:
	for i: int in int(max_seconds * Engine.physics_ticks_per_second):
		if condition.call():
			return true
		await physics_frame
	return condition.call()


func _build(ship: StringName = &"fighter") -> EchoBuild:
	var data: ShipData = load("res://data/ships/%s.tres" % ship) as ShipData
	var build := EchoBuild.new()
	build.ship_id = data.id
	build.ship_name = data.display_name
	build.design = data.design
	build.ability = data.ability.id
	return build


## A clean world with a ship that cannot die, and the Echo already fighting.
func _fight(build: EchoBuild) -> WaveSpawner:
	for child: Node in root.get_children():
		if child is Node2D:
			child.free()
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate() as Player
	world.add_child(player)
	player.damage_filters.append(func(_amount: int) -> int: return 0)
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 8
	spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(spawner)
	var wave := WaveData.new()
	wave.boss = EchoVault.make_boss(build)
	wave.boss.intro_time = 0.05
	spawner.start_wave(wave, player)
	await _until(func() -> bool: return spawner.current_boss.is_fighting, 2.0)
	return spawner


func _test_build_survives_the_profile() -> void:
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate() as Player
	root.add_child(player)
	var ship: ShipData = load("res://data/ships/fighter.tres") as ShipData
	var owned: Array[StringName] = []
	for id: StringName in [&"twin_barrel", &"rear_guard", &"mitosis"]:
		(load("res://data/items/%s.tres" % id) as ItemData).apply_to(player)
		owned.append(id)
	var build: EchoBuild = EchoBuild.capture(ship, player, owned)
	_check(build.barrels == 2 and build.rear_shot and build.has_behavior(&"mitosis"), "the build keeps how the ship shot")
	EchoVault.save_echo(_profile, build)
	_profile.load_profile()
	var loaded: Array[EchoBuild] = EchoVault.get_echoes(_profile)
	_check(loaded.size() == 1 and loaded[0].to_dict() == build.to_dict(), "it comes back the same after saving and loading")
	_check(loaded[0].get_items().size() == 3, "with its items")
	_check(EchoBuild.from_dict({"ship_id": "x", "design": "gone"}) == null, "a build of a ship that is gone is ignored")
	EchoVault.remove_echo(_profile, &"fighter")
	player.free()


func _test_vault() -> void:
	_check(not EchoVault.has_echo(_profile) and not EchoVault.has_echo(null), "no Echo at first")
	_check(EchoVault.roll_boss(_profile, RandomNumberGenerator.new()) == null, "and no boss to draw")
	var strong: EchoBuild = _build()
	strong.count = 5
	_check(EchoVault.save_echo(_profile, strong) and EchoVault.has_echo(_profile), "a win leaves an Echo")
	_check(not EchoVault.save_echo(_profile, _build()), "a weaker win does not replace it")
	_check(EchoVault.save_echo(_profile, _build(&"tank")) and EchoVault.get_echoes(_profile).size() == 2, "one Echo per ship")
	var boss: EchoBossData = EchoVault.roll_boss(_profile, RandomNumberGenerator.new(), 2.0)
	_check(boss.build != null and (boss.duplicate() as EchoBossData).build == boss.build, "the boss carries its build, also when copied")
	_profile.reset()
	_check(not EchoVault.has_echo(_profile), "erasing the progress erases them")


func _test_strength() -> void:
	var weak: EchoBuild = _build()
	var broken: EchoBuild = _build()
	broken.damage = 120.0
	broken.count = 5
	broken.barrels = 2
	broken.behaviors = [&"mitosis", &"orbit"]
	_check(weak.get_level() == 1 and broken.get_level() == EchoBuild.MAX_LEVEL, "power goes from 1 to 5 (%d, %d)" % [weak.get_level(), broken.get_level()])
	_check(EchoVault.make_boss(broken).max_health > EchoVault.make_boss(weak).max_health * 1.8, "a broken build has a tougher Echo")


func _test_every_ship_fights() -> void:
	for ship: ShipData in (load("res://data/ships/ship_catalog.tres") as ShipCatalog).ships:
		var spawner: WaveSpawner = await _fight(_build(ship.id))
		var boss: EchoBoss = spawner.current_boss as EchoBoss
		var shot: bool = await _until(func() -> bool: return spawner.get_projectile_count() > 0, 6.0)
		boss.apply_damage(ceili(boss.max_health * 0.4))
		var used: bool = await _until(func() -> bool: return boss.casting == ship.ability.id, 12.0)
		await _until(func() -> bool: return boss.casting == &"" and boss._ram_left <= 0.0, 4.0)
		_check(shot and used and boss.is_fighting, "%s: shoots and uses its ability (%s)" % [ship.id, ship.ability.id])
		boss.shield = 0
		boss.apply_damage(boss.health)
		_check(boss.is_defeated, "%s: can be beaten" % ship.id)


func _test_bullet_items() -> void:
	for kind: StringName in [&"helix", &"boomerang", &"orbit", &"mitosis", &"snowball", &"mine", &"singularity", &"fire_trail",
			&"wall_portal", &"laser_web", &"lead_shield"]:
		var build: EchoBuild = _build()
		build.behaviors = [kind]
		if kind in [&"helix", &"boomerang", &"orbit"]:
			build.motion = kind
		# A fan: the bullets on its sides miss and reach the end of their flight.
		build.count = 5
		build.spread_degrees = 20.0
		build.homing = 90.0 if kind == &"helix" or kind == &"snowball" else 0.0
		build.bounces = 5
		build.fragments = 6
		build.drones = true
		var spawner: WaveSpawner = await _fight(build)
		var most: Array[int] = [0]
		var left: Array[bool] = [false]
		await _until(func() -> bool:
			most[0] = maxi(most[0], spawner.get_projectile_count())
			var hazards: BossHazards = spawner.current_boss.get_hazards()
			left[0] = left[0] or hazards.get_blast_count() + hazards.get_pool_count() > 0
			return false, 8.0)
		_check(most[0] > 0 and most[0] <= 220, "%s: flies within the reserve (%d bullets)" % [kind, most[0]])
		if kind in [&"mine", &"singularity", &"fire_trail"]:
			_check(left[0], "%s: leaves something on the ground" % kind)


func _test_limits() -> void:
	var build: EchoBuild = _build()
	build.damage = 900.0
	build.attack_speed = 60.0
	build.count = 40
	build.barrels = 6
	build.spread_degrees = 30.0
	var spawner: WaveSpawner = await _fight(build)
	var boss: EchoBoss = spawner.current_boss as EchoBoss
	var data: EchoBossData = boss.echo_data()
	_check(data.get_hit_damage(build) == data.max_damage, "a huge hit is capped at %d" % data.max_damage)
	_check(boss.get_volley_size() <= data.max_bullets, "the volley is capped (%d)" % boss.get_volley_size())
	_check(boss.get_fire_rate() * float(boss.get_volley_size()) <= data.max_bullets_per_second + 0.01, "so are the bullets per second")


func _test_laser() -> void:
	var build: EchoBuild = _build(&"laser")
	build.laser = true
	build.count = 3
	var spawner: WaveSpawner = await _fight(build)
	var boss: EchoBoss = spawner.current_boss as EchoBoss
	var player: Player = boss.get_target() as Player
	var hits: Array[int] = [0]
	player.damage_filters.push_front(func(amount: int) -> int:
		hits[0] += 1
		return amount)
	var warned: bool = await _until(func() -> bool: return boss.weapon == EchoBoss.Weapon.WINDUP, 5.0)
	_check(warned and boss._beams.size() == 3 and hits[0] == 0, "laser: three beams, announced and harmless first")
	await _until(func() -> bool: return boss.weapon == EchoBoss.Weapon.PAUSE, 4.0)
	_check(hits[0] > 0 and spawner.get_projectile_count() == 0, "laser: burns a ship that stays there, no bullets")


func _test_shield() -> void:
	var build: EchoBuild = _build()
	build.shield = 3 * Balance.HULL_UNIT
	var spawner: WaveSpawner = await _fight(build)
	var boss: EchoBoss = spawner.current_boss as EchoBoss
	_check(boss.shield > 0, "a build with shield brings it")
	boss._body.take_damage(boss.shield + 5.0)
	_check(boss.shield == 0 and boss.health == boss.max_health, "the shield takes the hit")
	boss._body.take_damage(10.0)
	_check(boss.health == boss.max_health - 10, "then the hull does")


func _test_threat_attack() -> void:
	var spawner: WaveSpawner = await _fight(_build())
	var boss: EchoBoss = spawner.current_boss as EchoBoss
	var before: int = boss.get_telegraph().get_warning_count()
	boss._threat_attack()
	_check(boss.get_telegraph().get_warning_count() == before + 3, "threat 5: a cut that echoes twice, announced")


## The whole trip in run.tscn: win, save, meet it, beat it, take its item.
func _test_run() -> void:
	for child: Node in root.get_children():
		if child is Node2D:
			child.free()
	var game: Node = root.get_node(^"Game")
	game.selected_ship = load("res://data/ships/fighter.tres")
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	root.add_child(run)
	var before: Array[WaveData] = run.floors
	_check(before[13].boss_options.filter(func(b: BossData) -> bool: return b is EchoBossData).is_empty(), "run: no Echo before the first win")
	var inventory: ItemInventory = run.get_node(^"ItemInventory")
	for id: StringName in [&"twin_barrel", &"mitosis", &"split_prism"]:
		inventory.add_item(load("res://data/items/%s.tres" % id) as ItemData)
	(run.get_node(^"RunTracker") as RunTracker).record_win()
	_check(EchoVault.get_echoes(_profile).size() == 1, "run: winning saves the Echo")
	run.free()

	run = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	var shared: WaveData = run.floors[13]
	var options: int = shared.boss_options.size()
	root.add_child(run)
	var echoes: Array = run.floors[13].boss_options.filter(func(b: BossData) -> bool: return b is EchoBossData)
	_check(echoes.size() == 1, "run: next time it can be the boss of floor 14")
	_check(shared.boss_options.size() == options, "run: the shared floor is not changed")
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	var director: EchoDirector = run.get_node(^"EchoDirector")
	var boss: EchoBoss = (echoes[0] as BossData).scene.instantiate() as EchoBoss
	boss.setup(echoes[0], run.get_node(^"Player"), null, ARENA_BOUNDS)
	director._on_boss_spawned(boss)
	director._on_boss_defeated(echoes[0], Vector2.ZERO)
	boss.free()
	_check(not EchoVault.has_echo(_profile), "run: a beaten Echo rests")
	var offer: ItemOffer = run.get_node(^"ItemOffer")
	inventory = run.get_node(^"ItemInventory")
	inventory.add_item(load("res://data/items/twin_barrel.tres") as ItemData)
	var usual: Array[ItemData] = [load("res://data/items/hull_patch.tres") as ItemData]
	offer.offer(usual, Vector2.ZERO)
	var ids: Array = offer.get_choices().map(func(item: ItemData) -> String: return String(item.id))
	ids.sort()
	_check(ids == ["mitosis", "split_prism"], "run: it leaves its items, minus the ones you have %s" % [ids])
	offer.offer(usual, Vector2.ZERO)
	_check(offer.get_choices() == usual, "run: only once")
	offer.clear()
	run.free()
	game.selected_ship = null
