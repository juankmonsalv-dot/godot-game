extends SceneTree
## Automatic checks for enemy abilities: leeches split on death (and the wave
## waits for the children), ranged turrets hold their distance inside the arena,
## shoot the ship, and their bullets stop at walls and vanish with the wave.
## Run: godot --headless --path game -s res://tests/gameplay/enemy_abilities_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const LEECH: EnemyData = preload("res://data/enemies/leech.tres")
const LEECHLING: EnemyData = preload("res://data/enemies/leechling.tres")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const LEECH_PAIR: SquadData = preload("res://data/squads/leech_pair.tres")
const TURRET_PAIR: SquadData = preload("res://data/squads/turret_pair.tres")
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_data()
	await _test_leech_splits()
	await _test_contact_death_does_not_split()
	await _test_turret_holds_distance()
	await _test_turret_stays_in_bounds()
	await _test_turret_shoots_ship()
	await _test_bullets_stop_at_walls()
	await _test_bullets_cleared_with_wave()
	print("Enemy abilities: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _seconds(value: float) -> void:
	await _frames(int(value * Engine.physics_ticks_per_second))


## A one-squad floor built in code, so tests do not depend on floor balance.
func _single_squad_wave(squad: SquadData) -> WaveData:
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	return wave


func _new_spawner(world: Node2D) -> WaveSpawner:
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 4
	spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(spawner)
	return spawner


func _active_enemies(spawner: WaveSpawner) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for child: Node in spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			result.append(enemy)
	return result


func _test_data() -> void:
	_check(LEECH.splits() and LEECH.split_into == LEECHLING, "leech splits into leechlings")
	_check(not LEECHLING.splits(), "leechlings do not split again")
	var loop: EnemyData = LEECH.duplicate()
	loop.split_into = loop
	_check(not loop.splits(), "a type that splits into itself is ignored (no endless chain)")
	loop.split_into = null  # Break the reference cycle so it can be freed.


func _test_leech_splits() -> void:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var spawner: WaveSpawner = _new_spawner(world)
	var cleared: Array[int] = [0]
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	spawner.start_wave(_single_squad_wave(LEECH_PAIR), target)
	await _frames(2)
	_check(spawner.alive_count == 2, "leech pair spawns 2 enemies")
	var leech: Enemy = _active_enemies(spawner)[0]
	var death_position: Vector2 = leech.global_position
	leech.take_damage(999)
	_check(spawner.alive_count == 3, "killed leech leaves 2 leechlings (alive %d, expected 3)" % spawner.alive_count)
	var children: Array[Enemy] = []
	for enemy: Enemy in _active_enemies(spawner):
		if enemy.data == LEECHLING:
			children.append(enemy)
	_check(children.size() == 2, "2 leechlings are active")
	_check(children.size() == 2 and children[0] != leech and children[1] != leech, "the dead leech node is not reused as its own child")
	var near: bool = true
	for child: Enemy in children:
		near = near and child.global_position.distance_to(death_position) <= LEECH.radius + 0.1
	_check(near, "leechlings appear where the leech died")
	for enemy: Enemy in _active_enemies(spawner):
		if enemy.data == LEECH:
			enemy.take_damage(999)
	_check(spawner.alive_count == 4 and cleared[0] == 0, "wave is not cleared while leechlings live")
	for enemy: Enemy in _active_enemies(spawner):
		enemy.take_damage(999)
	_check(spawner.alive_count == 0 and cleared[0] == 1, "wave clears once after every leechling dies")
	world.free()


func _test_contact_death_does_not_split() -> void:
	var world: Node2D = _new_world()
	var player: Player = PLAYER_SCENE.instantiate()
	world.add_child(player)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_single_squad_wave(LEECH_PAIR), player)
	await _frames(1)
	for enemy: Enemy in _active_enemies(spawner):
		enemy.global_position = player.global_position
	await _frames(4)
	_check(spawner.alive_count == 0, "leeches that ram the ship die without splitting (alive %d)" % spawner.alive_count)
	world.free()


func _test_turret_holds_distance() -> void:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var near_turret: Enemy = _spawn_lone_enemy(world, TURRET, target, Vector2(120.0, 0.0))
	var far_turret: Enemy = _spawn_lone_enemy(world, TURRET, target, Vector2(0.0, 1100.0))
	await _seconds(8.0)
	var low: float = TURRET.preferred_distance - TURRET.distance_tolerance - 5.0
	var high: float = TURRET.preferred_distance + TURRET.distance_tolerance + 5.0
	var near_distance: float = near_turret.global_position.length()
	var far_distance: float = far_turret.global_position.length()
	_check(near_distance >= low and near_distance <= high, "turret too close backs off to %.0f px (band %.0f-%.0f)" % [near_distance, low, high])
	_check(far_distance >= low and far_distance <= high, "turret too far closes in to %.0f px (band %.0f-%.0f)" % [far_distance, low, high])
	world.free()


func _test_turret_stays_in_bounds() -> void:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	target.global_position = Vector2(-1100.0, -1100.0)  # Ship in a corner.
	var turret: Enemy = _spawn_lone_enemy(world, TURRET, target, Vector2(-1000.0, -1100.0))
	turret.move_bounds = ARENA_BOUNDS
	var inside: bool = true
	for i: int in 300:
		await physics_frame
		inside = inside and ARENA_BOUNDS.grow(0.01).has_point(turret.global_position)
	_check(inside, "turret backing off from a cornered ship stays inside the arena")
	world.free()


func _test_turret_shoots_ship() -> void:
	var world: Node2D = _new_world()
	var player: Player = PLAYER_SCENE.instantiate()
	player.invulnerability_time = 0.0
	world.add_child(player)
	var spawner: WaveSpawner = _new_spawner(world)
	var start_hp: int = player.hp
	var max_shots: int = 0
	spawner.start_wave(_single_squad_wave(TURRET_PAIR), player)
	for enemy: Enemy in _active_enemies(spawner):
		enemy.global_position = Vector2(TURRET.preferred_distance, 0.0).rotated(randf() * TAU)
	var time_to_fire: float = TURRET.fire_windup + TURRET.fire_interval + 0.5
	for i: int in int(time_to_fire * Engine.physics_ticks_per_second):
		await physics_frame
		max_shots = maxi(max_shots, spawner.get_projectile_count())
	_check(max_shots > 0, "turrets fire within %.1f s" % time_to_fire)
	await _seconds(TURRET.preferred_distance / TURRET.projectile_speed + 0.5)
	_check(player.hp < start_hp, "turret bullets damage the ship (hp %d -> %d)" % [start_hp, player.hp])
	world.free()


func _test_bullets_stop_at_walls() -> void:
	var world: Node2D = _new_world()
	var arena := Arena.new()
	arena.size = Vector2(400.0, 400.0)
	world.add_child(arena)
	var pool := EnemyProjectilePool.new()
	pool.prewarm_count = 0
	world.add_child(pool)
	await _frames(2)
	pool.fire(Vector2.ZERO, Vector2.RIGHT, 600.0, 1, 5.0, Color.WHITE)
	_check(pool.active_count == 1, "pool fires a bullet")
	await _seconds(0.6)
	_check(pool.active_count == 0, "enemy bullet stops at the arena wall")
	pool.fire(Vector2.ZERO, Vector2.LEFT, 100.0, 1, 0.2, Color.WHITE)
	await _seconds(0.4)
	_check(pool.active_count == 0 and pool.get_child_count() == 1, "expired bullets are reused, not recreated")
	world.free()


func _test_bullets_cleared_with_wave() -> void:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_single_squad_wave(TURRET_PAIR), target)
	for enemy: Enemy in _active_enemies(spawner):
		enemy.global_position = Vector2(TURRET.preferred_distance, 0.0)
	await _seconds(TURRET.fire_windup + TURRET.fire_interval + 0.2)
	_check(spawner.get_projectile_count() > 0, "bullets in flight before the wave ends")
	for enemy: Enemy in _active_enemies(spawner):
		enemy.take_damage(999)
	_check(spawner.get_projectile_count() == 0, "clearing the wave removes enemy bullets")
	spawner.start_wave(_single_squad_wave(TURRET_PAIR), target)
	for enemy: Enemy in _active_enemies(spawner):
		enemy.global_position = Vector2(TURRET.preferred_distance, 0.0)
	await _seconds(TURRET.fire_windup + TURRET.fire_interval + 0.2)
	spawner.stop_wave()
	_check(spawner.get_projectile_count() == 0, "stopping the wave (game over) removes enemy bullets")
	world.free()


func _spawn_lone_enemy(world: Node2D, enemy_data: EnemyData, target: Node2D, at: Vector2) -> Enemy:
	var enemy: Enemy = preload("res://entities/enemies/enemy.tscn").instantiate()
	world.add_child(enemy)
	enemy.activate(enemy_data, target, at)
	return enemy
