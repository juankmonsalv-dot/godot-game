extends SceneTree
## Titan enemies (lote de 23, 2026-12-20): each has data, sprite, sound and a
## squad in the titans theme; and the new mechanics work: manta bullet walls,
## lances through rocks, wallbreaker impact waves, drills breaking rocks, the
## ark bending the ship's bullets and the dreadnought's mounted turrets.
## Run: godot --headless --path game -s res://tests/gameplay/titan_enemies_test.gd

const NEW_ENEMIES: Array[StringName] = [&"ironclad", &"ark", &"manta", &"battering_ram",
		&"wallbreaker", &"javelin", &"driller", &"dreadnought"]
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)

var _failed: bool = false
var _scene: PackedScene = load("res://entities/enemies/enemy.tscn")


func _initialize() -> void:
	for id: StringName in NEW_ENEMIES + [&"dreadnought_turret"]:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		_check(data != null and data.id == id and data.theme == &"titans", "%s: data" % id)
		_check(EnemySprites.has_sprite(id, &""), "%s: sprite" % id)
	for id: StringName in NEW_ENEMIES:
		_check(_theme_has(&"titans", id), "%s: squad in titans" % id)
	await process_frame
	_check_manta_and_lancer()
	_check_rocks()
	_check_deflect()
	await _check_mounts()
	print("titan_enemies_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _check_manta_and_lancer() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var pool := EnemyProjectilePool.new()
	world.add_child(pool)
	var ship := Node2D.new()
	ship.position = Vector2(600, 0)
	world.add_child(ship)
	var manta_data: EnemyData = load("res://data/enemies/manta.tres")
	var manta: Enemy = _spawn(world, manta_data, ship, Vector2.ZERO, pool)
	manta._weapons.fire()
	var ys: Array[float] = []
	var parallel: bool = true
	for child: Node in pool.get_children():
		var bullet: EnemyProjectile = child as EnemyProjectile
		if bullet != null and bullet.is_active:
			ys.append(bullet.global_position.y)
			parallel = parallel and absf(bullet.rotation) < 0.01
	ys.sort()
	_check(ys.size() == manta_data.burst_count and parallel, "manta fires %d parallel bullets (%d)" % [manta_data.burst_count, ys.size()])
	if ys.size() >= 2:
		_check(is_equal_approx(ys[1] - ys[0], manta_data.burst_line_spacing), "manta wall spacing")
	pool.clear()
	var lancer: Enemy = _spawn(world, load("res://data/enemies/javelin.tres"), ship, Vector2(0, 300), pool)
	lancer._weapons.shoot(Vector2.RIGHT, 100.0)
	var lance: EnemyProjectile = null
	for child: Node in pool.get_children():
		if child is EnemyProjectile and (child as EnemyProjectile).is_active:
			lance = child
	_check(lance != null and lance._query.collision_mask == EnemyProjectile.PLAYER_MASK, "lance ignores rocks")
	world.free()


func _check_rocks() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var field := AsteroidField.new()
	world.add_child(field)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	field.generate(Rect2(-400, -400, 800, 800), 6, rng, Vector2(-2000, 0), 10.0)
	var count: int = field.get_count()
	_check(count > 0, "rocks generated")
	var ship := Node2D.new()
	world.add_child(ship)
	# Drill: breaks the rock it flies over.
	var drill: Enemy = _spawn(world, load("res://data/enemies/driller.tres"), ship, field.to_global(field._centers[0]))
	drill._abilities.update(0.016)
	_check(field.get_count() < count, "driller breaks rocks (%d -> %d)" % [count, field.get_count()])
	# Wallbreaker: a charge that hits the arena edge sends a ring of bullets.
	var pool := EnemyProjectilePool.new()
	world.add_child(pool)
	var breaker_data: EnemyData = load("res://data/enemies/wallbreaker.tres")
	var breaker: Enemy = _spawn(world, breaker_data, ship, Vector2(1100, 0), pool)
	breaker.move_bounds = ARENA_BOUNDS
	breaker._aim = Vector2.RIGHT
	breaker._dash_state = Enemy.DashState.DASH
	breaker._dash_left = breaker_data.dash_distance
	breaker._movement.dash(0.5)
	_check(breaker._dash_state == Enemy.DashState.RECOVER and pool.active_count == breaker_data.impact_burst_count,
			"wallbreaker impact wave (%d bullets)" % pool.active_count)
	world.free()


func _check_deflect() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var ship := Node2D.new()
	world.add_child(ship)
	var ark_data: EnemyData = load("res://data/enemies/ark.tres")
	var ark: Enemy = _spawn(world, ark_data, ship, Vector2.ZERO)
	_check(Enemy.deflectors.has(ark), "ark registers as deflector")
	var bullet: PlayerProjectile = load(PlayerProjectile.SCENE_PATH).instantiate()
	world.add_child(bullet)
	ark._age = 0.0  # The field starts its working time.
	# Far bullet heading just above the ark: bends away (further up, -y).
	bullet.global_position = Vector2(-200, -10)
	bullet.velocity = Vector2(900, 0)
	bullet._deflect(0.1)
	_check(bullet.velocity.y < 0.0 and is_equal_approx(bullet.velocity.length(), 900.0), "ark bends bullets away")
	# Up close (inside the inner radius) it does nothing.
	bullet.global_position = Vector2(-60, -10)
	bullet.velocity = Vector2(900, 0)
	bullet._deflect(0.1)
	_check(bullet.velocity.is_equal_approx(Vector2(900, 0)), "close shots are not bent")
	# The field rests now and then: far shots go straight.
	ark._age = ark_data.deflect_on_time + 0.1
	bullet.global_position = Vector2(-200, -10)
	bullet._deflect(0.1)
	_check(not ark.is_deflecting() and bullet.velocity.is_equal_approx(Vector2(900, 0)), "a resting field bends nothing")
	ark._age = ark_data.deflect_on_time + ark_data.deflect_off_time + 0.1
	_check(ark.is_deflecting(), "and the field comes back")
	ark.destroy()
	_check(not Enemy.deflectors.has(ark), "dead ark stops deflecting")
	world.free()


func _check_mounts() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var target := Node2D.new()
	target.position = Vector2(0, 0)
	world.add_child(target)
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 4
	spawner.spawn_bounds = ARENA_BOUNDS
	spawner.rng_seed = 5
	world.add_child(spawner)
	var dread_data: EnemyData = load("res://data/enemies/dreadnought.tres")
	var member := SquadMember.new()
	member.enemy = dread_data
	var squad := SquadData.new()
	squad.members.append(member)
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	spawner.start_wave(wave, target)
	for i: int in 5:
		await process_frame
	var dread: Enemy = null
	for enemy: Enemy in spawner.get_active_enemies():
		if enemy.data == dread_data:
			dread = enemy
	_check(dread != null and dread.get_mounts().size() == 2, "dreadnought carries 2 turrets")
	_check(spawner.alive_count == 3, "turrets count for the wave (%d)" % spawner.alive_count)
	if dread != null and dread.get_mounts().size() == 2:
		var first: Enemy = dread.get_mounts()[0]
		var second: Enemy = dread.get_mounts()[1]
		dread.global_position += Vector2(50, 0)
		second._physics_process(0.016)
		_check(second.get_host() == dread and second.global_position.distance_to(dread.global_position) < 40.0, "turret rides along")
		var interval: float = second._fire_interval
		first.take_damage(999.0)
		_check(second._fire_interval < interval, "the other turret fires faster")
		dread.take_damage(9999.0)
		_check(not second.is_active and spawner.alive_count == 0, "turrets fall with the dreadnought")
	spawner.stop_wave()
	world.free()


func _theme_has(theme_id: StringName, enemy_id: StringName) -> bool:
	for theme: EnemyTheme in ThemeCatalog.get_themes():
		if theme.id == theme_id:
			for squad: SquadData in theme.squads:
				for squad_member: SquadMember in squad.members:
					if squad_member.enemy != null and squad_member.enemy.id == enemy_id:
						return true
	return false


func _spawn(world: Node, data: EnemyData, ship: Node2D, at: Vector2, pool: EnemyProjectilePool = null) -> Enemy:
	var enemy: Enemy = _scene.instantiate()
	world.add_child(enemy)
	enemy.activate(data, ship, at, pool)
	return enemy


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failed = true
		push_error("titan_enemies_test: " + message)
		print("  FAIL ", message)
