extends SceneTree
## Automatic checks for bullet behaviours and the central synergy table
## (BulletSynergies): orbit, boomerang, lead shield, mine and their combos.
## Run: godot --headless --path game -s res://tests/items/bullet_synergies_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const POOL_SCENE: Script = preload("res://entities/enemies/enemy_projectile_pool.gd")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const ORBIT_RING: ItemData = preload("res://data/items/orbit_ring.tres")
const LEAD_SHIELD: ItemData = preload("res://data/items/lead_shield.tres")
const BOOMERANG: ItemData = preload("res://data/items/boomerang.tres")
const MINELAYER: ItemData = preload("res://data/items/minelayer.tres")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_resolve()
	await _test_orbit()
	await _test_boomerang()
	await _test_boomerang_orbit()
	await _test_mine()
	await _test_lead_shield()
	await _test_crowd_timing()
	print("Bullet synergies: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _new_world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	return world


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _add_player(world: Node2D, items: Array) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	player.projectile_parent = world
	world.add_child(player)
	for entry: Variant in items:
		var item: ItemData = entry
		item.apply_to(player)
	return player


func _add_enemy(world: Node2D, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	world.add_child(enemy)
	enemy.activate(CHASER, null, at)
	enemy.set_meta(&"killed", false)
	enemy.died.connect(func(e: Enemy, by_player: bool) -> void: e.set_meta(&"killed", by_player))
	return enemy


## A bullet fired by `player` with its current stats.
func _fire(world: Node2D, player: Player, direction: Vector2, damage: float = 99.0) -> PlayerProjectile:
	var stats: ProjectileStats = player.get_projectile_stats()
	stats.damage = damage
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup_with_stats(player.global_position, direction, stats)
	bullet.shooter = player
	world.add_child(bullet)
	return bullet


func _test_resolve() -> void:
	var plain := ProjectileStats.new()
	BulletSynergies.resolve(plain)
	_check(plain.motion == null and plain.synergies.is_empty(), "no behaviours: straight bullet, no synergies")
	var stats := ProjectileStats.new()
	for item: ItemData in [ORBIT_RING, BOOMERANG, MINELAYER, LEAD_SHIELD]:
		item.projectile_modifiers[0].apply_flat(stats)
	stats.fragments = 2
	BulletSynergies.resolve(stats)
	_check(stats.motion != null and stats.motion.get_kind() == &"boomerang", "boomerang owns the movement over orbit")
	var expected: Array[StringName] = [&"boomerang_orbit", &"boomerang_mine", &"orbit_mine", &"orbit_shield",
		&"mine_shield", &"mine_fragments"]
	var missing: Array[StringName] = []
	for id: StringName in expected:
		if not stats.synergies.has(id):
			missing.append(id)
	_check(missing.is_empty() and not stats.synergies.has(&"mine_chain"), "the table turns on the right synergies (missing %s)" % [missing])
	var rules: BulletSynergies = BulletSynergies.get_rules()
	rules.disabled_synergies = [&"orbit_shield"]
	BulletSynergies.resolve(stats)
	_check(not stats.synergies.has(&"orbit_shield"), "a disabled synergy stays off")
	rules.disabled_synergies = []
	for entry: Dictionary in BulletSynergies.TABLE:
		_check(BulletSynergies.describe(entry["id"]) != "", "synergy %s explains itself" % entry["id"])


func _test_orbit() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [ORBIT_RING])
	await _frames(1)
	var bullet: PlayerProjectile = _fire(world, player, Vector2.RIGHT)
	var lifetime: float = player.get_projectile_stats().lifetime
	await _frames(int((lifetime + 0.5) * 60.0))
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var alive: bool = is_instance_valid(bullet) and not bullet.is_queued_for_deletion()
	_check(alive and OrbitBehavior.is_orbiting(bullet), "Anillo orbital: the bullet circles past its normal range")
	if alive:
		var distance: float = bullet.global_position.distance_to(player.global_position)
		var expected: float = bullet.memo[&"orbit_distance"]
		_check(expected > rules.orbit_radius and absf(distance - expected) < 8.0, "it circles past the first radius (%.0f px)" % distance)
		var before: float = distance
		var angle: float = player.global_position.angle_to_point(bullet.global_position)
		player.global_position += Vector2(200.0, 0.0)
		await _frames(30)
		distance = bullet.global_position.distance_to(player.global_position)
		_check(absf(distance - before - rules.orbit_growth * 0.5) < 8.0, "and drifts away while it follows the ship (%.0f -> %.0f px)" % [before, distance])
		_check(absf(angle_difference(angle, player.global_position.angle_to_point(bullet.global_position))) > 0.5, "while it keeps turning")
	_check(OrbitBehavior.orbiting_count == 1, "one bullet counted in orbit")
	world.free()
	_check(OrbitBehavior.orbiting_count == 0, "freed bullets release the orbit cap")


func _test_boomerang() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [BOOMERANG])
	await _frames(1)
	var enemy: Enemy = _add_enemy(world, Vector2(-150.0, 0.0))
	await _frames(1)
	enemy.global_position = Vector2(-150.0, 0.0)
	# Fired away from the enemy: only the way back can hit it... but the ship
	# catches it first, so put the ship between: fire from behind the enemy.
	player.global_position = Vector2(-300.0, 0.0)
	var bullet: PlayerProjectile = _fire(world, player, Vector2.LEFT)
	var farthest: float = 0.0
	var turned: bool = false
	for i: int in 240:
		await physics_frame
		if not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			break
		farthest = maxf(farthest, bullet.global_position.distance_to(player.global_position))
		turned = turned or bullet.phase == BoomerangBehavior.PHASE_BACK
	_check(turned and farthest > 100.0, "Bumerán: flies out %.0f px and turns back" % farthest)
	_check(not is_instance_valid(bullet), "the ship catches it")
	world.free()


func _test_boomerang_orbit() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [BOOMERANG, ORBIT_RING])
	await _frames(1)
	var bullet: PlayerProjectile = _fire(world, player, Vector2.RIGHT)
	var orbited: bool = false
	for i: int in 300:
		await physics_frame
		if not is_instance_valid(bullet):
			break
		if OrbitBehavior.is_orbiting(bullet):
			orbited = true
			break
	_check(orbited, "boomerang_orbit: the caught boomerang starts orbiting")
	world.free()


func _test_mine() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [MINELAYER])
	await _frames(1)
	var bullet: PlayerProjectile = _fire(world, player, Vector2.RIGHT)
	bullet.set_lifetime(0.1)
	await _frames(20)
	_check(is_instance_valid(bullet) and bullet.parked, "Minador: an expired bullet stays as a mine")
	_check(MineBehavior.get_mine_count() == 1, "one mine counted")
	var at: Vector2 = bullet.global_position if is_instance_valid(bullet) else Vector2.ZERO
	var enemy: Enemy = _add_enemy(world, at + Vector2(30.0, 0.0))
	await _frames(1)
	enemy.global_position = at + Vector2(30.0, 0.0)
	await _frames(20)
	_check(not is_instance_valid(bullet) and enemy.get_meta(&"killed"), "an enemy close by sets it off and dies")
	var rules: BulletSynergies = BulletSynergies.get_rules()
	for i: int in rules.mine_max + 3:
		var extra: PlayerProjectile = _fire(world, player, Vector2.from_angle(i * 0.4))
		extra.set_lifetime(0.05)
	await _frames(15)
	_check(MineBehavior.get_mine_count() == rules.mine_max, "never more than %d mines (%d)" % [rules.mine_max, MineBehavior.get_mine_count()])
	world.free()
	_check(MineBehavior.get_mine_count() == 0, "freed mines leave the list")


func _test_lead_shield() -> void:
	for shielded: bool in [false, true]:
		var world: Node2D = _new_world()
		var pool: EnemyProjectilePool = POOL_SCENE.new()
		pool.prewarm_count = 4
		world.add_child(pool)
		var player: Player = _add_player(world, [LEAD_SHIELD] if shielded else [])
		await _frames(1)
		player.global_position = Vector2(0.0, 300.0)
		var stats: ProjectileStats = player.get_projectile_stats()
		var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
		bullet.setup_with_stats(Vector2.ZERO, Vector2.RIGHT, stats)
		world.add_child(bullet)
		pool.fire(Vector2(400.0, 0.0), Vector2.LEFT, 300.0, 1, 3.0, Color.RED)
		await _frames(40)
		if shielded:
			_check(pool.active_count == 0 and is_instance_valid(bullet), "Escudo de plomo: the bullet erases the enemy bullet and keeps going")
		else:
			_check(pool.active_count == 1, "without it, enemy bullets fly through")
		world.free()


## Many orbiting shield bullets, mines and enemy bullets at once cost about
## the same as plain bullets (the enemy bullets themselves dominate).
func _test_crowd_timing() -> void:
	await _crowd_ms([])
	var plain: float = await _crowd_ms([])
	var loaded: float = await _crowd_ms([ORBIT_RING, LEAD_SHIELD, MINELAYER])
	print("  info physics frame, 40 bullets + 120 enemy bullets: plain %.2f ms, with behaviours %.2f ms" % [plain, loaded])
	_check(loaded < plain + 3.0, "behaviours add little to the physics frame")


func _crowd_ms(items: Array) -> float:
	var world: Node2D = _new_world()
	var pool: EnemyProjectilePool = POOL_SCENE.new()
	world.add_child(pool)
	var player: Player = _add_player(world, items)
	await _frames(1)
	for i: int in 40:
		_fire(world, player, Vector2.from_angle(TAU * i / 40.0))
	for i: int in 120:
		var from := Vector2.from_angle(TAU * i / 120.0) * 600.0
		pool.fire(from, -from.normalized(), 120.0, 1, 6.0, Color.RED)
	await _frames(30)
	var ms: float = 0.0
	for i: int in 60:
		await physics_frame
		ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0 / 60.0
	if not items.is_empty():
		_check(OrbitBehavior.orbiting_count <= BulletSynergies.get_rules().orbit_max_bullets, "orbit cap holds (%d)" % OrbitBehavior.orbiting_count)
	world.free()
	return ms
