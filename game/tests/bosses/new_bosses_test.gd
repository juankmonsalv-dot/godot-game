extends SceneTree
## Automatic checks for the 2026-12 bosses (Corsario Ancla, Oráculo del Vacío,
## Forja Titán, Doble Espejo) and for floors that draw their boss.
## Run: godot --headless --path game -s res://tests/bosses/new_bosses_test.gd
## Exits with code 1 if any check fails.

const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
const IDS: Array[StringName] = [&"corsair", &"oracle", &"forge", &"mirror", &"singular"]

## Stands in for the ship: takes hits without dying.
class Dummy:
	extends Node2D
	var damage_taken: int = 0

	func take_damage(amount: int) -> void:
		damage_taken += amount

var _failures: int = 0
var _target: Dummy


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_floors_draw_their_boss()
	for id: StringName in IDS:
		await _test_full_fight(id)
	await _test_corsair_guns()
	await _test_corsair_anchor()
	await _test_oracle_mirrors()
	await _test_oracle_clones()
	await _test_forge_furnace_and_belts()
	await _test_forge_slag()
	await _test_mirror_copies_ship()
	await _test_singular_rings()
	await _test_singular_pull()
	await _test_singular_threat_attack()
	print("New bosses: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _until(condition: Callable, max_seconds: float) -> bool:
	for i: int in int(max_seconds * Engine.physics_ticks_per_second):
		if condition.call():
			return true
		await physics_frame
	return condition.call()


func _load(id: StringName) -> BossData:
	var data: BossData = (load("res://data/bosses/%s.tres" % id) as BossData).duplicate() as BossData
	data.intro_time = 0.05
	return data


func _start(data: BossData, target: Node2D = null) -> WaveSpawner:
	for child: Node in root.get_children():
		if child is Node2D:
			child.free()
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	_target = Dummy.new()
	world.add_child(_target)
	if target != null:
		world.add_child(target)
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 8
	spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(spawner)
	var wave := WaveData.new()
	wave.boss = data
	spawner.start_wave(wave, target if target != null else _target)
	return spawner


func _fighting(data: BossData, target: Node2D = null) -> WaveSpawner:
	var spawner: WaveSpawner = _start(data, target)
	await _until(func() -> bool: return spawner.current_boss.is_fighting, 2.0)
	return spawner


## Takes the boss's health down to `fraction`.
func _hurt_to(boss: Boss, fraction: float) -> void:
	boss.apply_damage(boss.health - floori(float(boss.max_health) * fraction))
	await _frames(2)


func _test_floors_draw_their_boss() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var expected: Dictionary = {
		7: "borer corsair dredger mother_leech ringmaster", 14: "fortress medusa midnight mirror oracle", 20: "forge king mirror orbital source",
	}
	for number: int in expected:
		var wave: WaveData = load("res://data/waves/floor_%02d.tres" % number)
		var seen: Dictionary = {}
		var mirror_health: int = 0
		for i: int in 300:
			var rolled: WaveData = wave.roll_boss(rng)
			seen[rolled.boss.id] = seen.get(rolled.boss.id, 0) + 1
			if rolled.boss.id == &"mirror":
				mirror_health = rolled.boss.max_health
		var ids := PackedStringArray(seen.keys())
		ids.sort()
		_check(" ".join(ids) == expected[number], "floor %d draws %s" % [number, seen])
		if number == 14:
			_check(seen[&"mirror"] < seen[&"oracle"], "the mirror is the rare one")
		if number == 20:
			_check(mirror_health == 36000, "the mirror grows on the last floor (%d)" % mirror_health)
		for theme: EnemyTheme in ThemeCatalog.get_stage_themes(wave.stage):
			var own: PackedStringArray = []
			for option: BossData in [wave.boss] + wave.boss_options:
				if option.theme == theme.id:
					own.append(option.id)
			_check(not own.is_empty(), "floor %d has the boss of %s" % [number, theme.id])
			for i: int in 50:
				var id: StringName = wave.roll_boss(rng, theme).boss.id
				_check(own.has(id) or (id == &"mirror" and number > 7), "floor %d, %s: boss %s" % [number, theme.id, id])
	var plain: WaveData = load("res://data/waves/floor_01.tres")
	_check(plain.roll_boss(rng) == plain, "a floor without options stays as it is")


## Plays the whole fight: every phase, warnings, bullets and the end of the floor.
func _test_full_fight(id: StringName) -> void:
	var spawner: WaveSpawner = _start(_load(id))
	var boss: Boss = spawner.current_boss
	var cleared: Array[int] = [0]
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	_check(boss != null and not boss.is_fighting, "%s: appears with an intro" % id)
	await _until(func() -> bool: return boss.is_fighting, 2.0)
	var most_bullets: int = 0
	var warned: bool = false
	for fraction: float in [0.6, 0.3]:
		for i: int in 480:
			await physics_frame
			most_bullets = maxi(most_bullets, spawner.get_projectile_count())
			warned = warned or boss.get_telegraph().get_warning_count() > 0
		await _hurt_to(boss, fraction)
	for i: int in 900:
		await physics_frame
		most_bullets = maxi(most_bullets, spawner.get_projectile_count())
	_check(boss.phase == 2, "%s: reaches phase 3" % id)
	_check(warned and most_bullets > 5, "%s: warns and shoots (%d bullets)" % [id, most_bullets])
	_check(most_bullets <= boss.data.projectile_reserve, "%s: its bullets fit in the reserve (%d of %d)" % [id, most_bullets, boss.data.projectile_reserve])
	_check(ARENA_BOUNDS.has_point(boss.global_position), "%s: stays in the arena" % id)
	boss.apply_damage(boss.health)
	await _frames(3)
	_check(cleared[0] == 1 and spawner.current_boss == null, "%s: beating it clears the floor" % id)


func _test_corsair_guns() -> void:
	var spawner: WaveSpawner = await _fighting(_load(&"corsair"))
	var boss: Corsair = spawner.current_boss as Corsair
	var gun: BossPart = boss.get_guns()[0]
	gun.take_damage(boss.corsair_data().cannon_health)
	_check(not gun.is_active and boss.health < boss.max_health, "corsair: a gun breaks and counts for its health")
	await _hurt_to(boss, 0.6)
	_check(gun.is_active, "corsair: the crew mounts the guns again in the next phase")


func _test_corsair_anchor() -> void:
	var data: CorsairData = _load(&"corsair") as CorsairData
	data.attack_pause = 0.2
	var spawner: WaveSpawner = await _fighting(data)
	var boss: Corsair = spawner.current_boss as Corsair
	await _hurt_to(boss, 0.6)
	var caught: bool = await _until(func() -> bool: return boss.attack == Corsair.Attack.ANCHOR_DRAG, 25.0)
	_check(caught, "corsair: the anchor catches a ship that stays still")
	var before: float = _target.global_position.distance_to(boss.global_position)
	await _frames(20)
	_check(_target.global_position.distance_to(boss.global_position) < before - 40.0, "corsair: and drags it in")
	_check(await _until(func() -> bool: return boss.attack == Corsair.Attack.SAIL, 5.0), "corsair: then lets go")


func _test_oracle_mirrors() -> void:
	var spawner: WaveSpawner = await _fighting(_load(&"oracle"))
	var boss: Oracle = spawner.current_boss as Oracle
	_check(boss.get_active_mirrors().size() == 2, "oracle: two mirrors guard it")
	var bullets: int = spawner.get_projectile_count()
	var mirror: BossPart = boss.get_active_mirrors()[0]
	mirror.take_damage(3)
	mirror.take_damage(3)
	_check(spawner.get_projectile_count() == bullets + 1, "oracle: a mirror gives the shot back, not one per hit")
	_check(boss.health == boss.max_health, "oracle: hitting a mirror does not hurt it")
	mirror.take_damage(boss.oracle_data().mirror_health)
	_check(not mirror.is_active, "oracle: mirrors break")
	await _hurt_to(boss, 0.3)
	_check(boss.get_active_mirrors().size() == 4, "oracle: four mirrors in phase 3")


func _test_oracle_clones() -> void:
	var data: OracleData = _load(&"oracle") as OracleData
	data.jump_interval = 2.0
	var spawner: WaveSpawner = await _fighting(data)
	var boss: Oracle = spawner.current_boss as Oracle
	var start: Vector2 = boss.global_position
	_check(await _until(func() -> bool: return boss.global_position != start, 8.0), "oracle: it jumps")
	_check(boss.get_active_clones().is_empty(), "oracle: no copies in phase 1")
	await _hurt_to(boss, 0.6)
	_check(await _until(func() -> bool: return boss.get_active_clones().size() == 2, 6.0), "oracle: two copies from phase 2")
	_check(boss.global_position.distance_to(_target.global_position) >= Oracle.SAFE_LANDING - 1.0, "oracle: never lands on the ship")
	var before: int = boss.health
	var clone: BossPart = boss.get_active_clones()[0]
	clone.take_damage(data.clone_health)
	_check(not clone.is_active and boss.health == before, "oracle: a copy pops without hurting it")


func _test_forge_furnace_and_belts() -> void:
	var data: ForgeData = _load(&"forge") as ForgeData
	data.belt_interval = 1.0
	var spawner: WaveSpawner = await _fighting(data)
	var boss: Forge = spawner.current_boss as Forge
	_check(is_equal_approx(boss.get_furnace_damage(), 1.0), "forge: normal damage at first")
	_check(await _until(func() -> bool: return boss.is_open(), 6.0), "forge: the furnace opens after the hammer")
	_check(_target.damage_taken >= data.hammer_damage, "forge: the hammer hurts who stays under it")
	var before: int = boss.health
	boss.get_body().take_damage(10)
	_check(before - boss.health == 20, "forge: open, it takes double")
	_check(await _until(func() -> bool: return boss.count_minions() > 0, 4.0), "forge: the belt builds turrets")
	_check(not boss.get_belts()[1].is_active, "forge: the second belt waits for phase 2")
	boss.get_belts()[0].take_damage(data.belt_health)
	await _hurt_to(boss, 0.6)
	_check(not boss.get_belts()[0].is_active and boss.get_belts()[1].is_active, "forge: a broken belt stays broken, the other one starts")
	await _frames(900)
	_check(boss.count_minions() <= data.turret_limit, "forge: never more than %d turrets" % data.turret_limit)


func _test_forge_slag() -> void:
	var data: ForgeData = _load(&"forge") as ForgeData
	data.attack_pause = 0.2
	data.open_time = 0.3
	var spawner: WaveSpawner = await _fighting(data)
	var boss: Forge = spawner.current_boss as Forge
	await _hurt_to(boss, 0.6)
	_check(await _until(func() -> bool: return boss.get_hazards().get_pool_count() > 0, 12.0), "forge: slag leaves burning pools")
	var before: int = _target.damage_taken
	await _frames(40)
	_check(_target.damage_taken > before, "forge: the pools burn")


func _test_mirror_copies_ship() -> void:
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate() as Player
	var modifier := ProjectileModifier.new()
	modifier.extra_barrels = 1
	player.add_projectile_modifier(modifier)
	var spawner: WaveSpawner = await _fighting(_load(&"mirror"), player)
	var boss: MirrorBoss = spawner.current_boss as MirrorBoss
	var shot: bool = await _until(func() -> bool: return spawner.get_projectile_count() > 0, 6.0)
	_check(shot and spawner.get_projectile_count() == 2, "mirror: copies the ship's double cannon (%d)" % spawner.get_projectile_count())
	await _hurt_to(boss, 0.3)
	_check(boss.get_active_bodies().size() == 2, "mirror: splits in two in phase 3")
	var card := CardData.new()
	card.card_type = CardData.CardType.DEFENSE
	var before: int = boss.health
	boss._play_card(card)
	_check(boss.health > before, "mirror: a defense card mends it")
	for i: int in boss.mirror_data().max_card_heals:
		boss._play_card(card)
	before = boss.health
	var bullets: int = spawner.get_projectile_count()
	boss._play_card(card)
	_check(boss.health == before and spawner.get_projectile_count() > bullets, "mirror: its heals run out, then it fires a ring")


## The rings stop shots; the gaps let them reach the core.
func _test_singular_rings() -> void:
	var spawner: WaveSpawner = await _fighting(_load(&"singular"))
	var boss: Singular = spawner.current_boss as Singular
	await _frames(2)
	_check(boss.get_outer_ring().is_active and not boss.get_inner_ring().is_active, "singular: starts with one ring")
	var ring: RingPart = boss.get_outer_ring()
	boss.set_physics_process(false)
	ring.rotation = 0.0
	await _frames(2)
	_check(_first_hit(boss, 0.0) == boss.get_core(), "singular: a shot through the gap reaches the core")
	_check(_first_hit(boss, PI / 3.0) == ring, "singular: the ring stops the rest")
	boss.set_physics_process(true)
	await _hurt_to(boss, 0.6)
	await _frames(2)
	_check(boss.get_inner_ring().is_active, "singular: the second ring closes in phase 2")
	await _hurt_to(boss, 0.3)
	await _frames(2)
	_check(not ring.is_active and not boss.get_inner_ring().is_active, "singular: the rings break in phase 3")
	_check(_first_hit(boss, PI / 3.0) == boss.get_core(), "singular: the core is open from every side")


func _first_hit(boss: Boss, angle: float) -> Object:
	var from: Vector2 = boss.global_position + Vector2.from_angle(angle) * 400.0
	var query := PhysicsRayQueryParameters2D.create(from, boss.global_position, 2)
	query.collide_with_areas = true
	return boss.get_world_2d().direct_space_state.intersect_ray(query).get("collider")


func _test_singular_pull() -> void:
	var spawner: WaveSpawner = await _fighting(_load(&"singular"))
	var boss: Singular = spawner.current_boss as Singular
	_target.global_position = boss.global_position + Vector2(400.0, 0.0)
	await _frames(60)
	_check(_target.global_position.distance_to(boss.global_position) < 390.0, "singular: drags the ship in")
	_check(await _until(func() -> bool: return boss.attack == Singular.Attack.COLLAPSE, 15.0), "singular: collapses")
	var strongest: float = 0.0
	for distance: int in range(40, 1200, 20):
		strongest = maxf(strongest, boss.get_pull_speed(float(distance)))
	_check(strongest > 60.0 and strongest < 200.0, "singular: the slowest ship can fly out (%d px/s)" % strongest)
	_target.global_position = boss.global_position + Vector2(150.0, 0.0)
	var before: int = _target.damage_taken
	await _until(func() -> bool: return boss.attack == Singular.Attack.EJECT, 5.0)
	_check(_target.damage_taken > before, "singular: staying close hurts")


func _test_singular_threat_attack() -> void:
	var spawner: WaveSpawner = await _fighting(_load(&"singular"))
	var boss: Singular = spawner.current_boss as Singular
	_target.global_position = boss.global_position + Vector2(500.0, 0.0)
	var before: int = _target.damage_taken
	boss.call(&"_threat_attack")
	await _frames(20)
	_check(_target.damage_taken == before, "singular: the beams of threat 5 warn first")
	boss.set_physics_process(false)
	await _frames(100)
	_check(_target.damage_taken > before, "singular: and one goes through the ship")
