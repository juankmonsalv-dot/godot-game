extends SceneTree
## Automatic checks for the difficulty modifiers of issue #63: neutral
## modifiers leave enemies as before; the floor curve or the direct values
## reach the enemies (fire rate, predictive aim, health), predictive shooters
## aim ahead of a moving ship, and the floor data grows from floor 1 to 20.
## Run: godot --headless --path game -s res://tests/gameplay/difficulty_test.gd
## Exits with code 1 if any check fails.

const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const TURRET_PAIR: SquadData = preload("res://data/squads/turret_pair.tres")
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_intercept_time()
	_test_floor_data()
	await _test_switches_off()
	await _test_switches_on()
	await _test_direct_values()
	await _test_predictive_aims_ahead()
	DifficultyModifiers.reset()
	print("Difficulty: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _wave(chance: float, fire_rate: float, projectile_speed: float) -> WaveData:
	var spawn := WaveSpawn.new()
	spawn.squad = TURRET_PAIR
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	wave.enemy_predictive_chance = chance
	wave.enemy_fire_rate_multiplier = fire_rate
	wave.enemy_projectile_speed_multiplier = projectile_speed
	return wave


func _new_spawner(world: Node2D) -> WaveSpawner:
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 4
	spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(spawner)
	return spawner


func _new_target(world: Node2D) -> CharacterBody2D:
	var target := CharacterBody2D.new()
	world.add_child(target)
	return target


func _test_intercept_time() -> void:
	# Target 300 px away moving sideways at 200 px/s, bullet at 500 px/s:
	# 300² + (200t)² = (500t)²  ->  t = sqrt(90000 / 210000).
	var t: float = Enemy._intercept_time(Vector2(300.0, 0.0), Vector2(0.0, 200.0), 500.0)
	_check(is_equal_approx(t, sqrt(90000.0 / 210000.0)), "intercept time solves the meeting point (%.3f s)" % t)
	var still: float = Enemy._intercept_time(Vector2(300.0, 0.0), Vector2.ZERO, 300.0)
	_check(is_equal_approx(still, 1.0), "a still target is reached in distance / speed")
	var far: float = Enemy._intercept_time(Vector2(3000.0, 0.0), Vector2(0.0, 900.0), 300.0)
	_check(far <= 1.5, "a target faster than the bullet gets a capped guess")


func _test_floor_data() -> void:
	var first: WaveData = load("res://data/waves/floor_01.tres")
	var last: WaveData = load("res://data/waves/floor_20.tres")
	_check(first.enemy_predictive_chance < last.enemy_predictive_chance, "predictive chance grows from floor 1 to 20")
	_check(first.enemy_projectile_speed_multiplier < last.enemy_projectile_speed_multiplier, "bullet speed grows from floor 1 to 20")
	_check(first.enemy_fire_rate_multiplier < last.enemy_fire_rate_multiplier, "fire rate grows from floor 1 to 20")


func _test_switches_off() -> void:
	DifficultyModifiers.reset()
	var world: Node2D = _new_world()
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave(1.0, 2.0, 2.0), _new_target(world))
	await physics_frame
	var enemies: Array[Enemy] = spawner.get_active_enemies()
	_check(not enemies.is_empty(), "the test wave spawns turrets")
	for enemy: Enemy in enemies:
		_check(not enemy.is_predictive(), "neutral modifiers: turret aims at the ship, not ahead")
		_check(is_equal_approx(enemy.get_fire_interval(), TURRET.fire_interval), "neutral modifiers: fire interval unchanged (floor curve ignored)")
	spawner.stop_wave()
	world.free()


func _test_switches_on() -> void:
	DifficultyModifiers.reset()
	DifficultyModifiers.use_floor_curve = true
	var world: Node2D = _new_world()
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave(1.0, 2.0, 1.5), _new_target(world))
	await physics_frame
	var enemies: Array[Enemy] = spawner.get_active_enemies()
	for enemy: Enemy in enemies:
		_check(enemy.is_predictive(), "floor curve, chance 1: turret aims ahead")
		_check(is_equal_approx(enemy.get_fire_interval(), TURRET.fire_interval / 2.0), "floor curve: fire rate x2 halves the interval")
	spawner.stop_wave()
	spawner.start_wave(_wave(0.0, 1.0, 1.0), _new_target(world))
	await physics_frame
	for enemy: Enemy in spawner.get_active_enemies():
		_check(not enemy.is_predictive(), "floor curve, chance 0: turret aims at the ship")
	spawner.stop_wave()
	world.free()


func _test_direct_values() -> void:
	DifficultyModifiers.reset()
	DifficultyModifiers.predictive_chance = 1.0
	DifficultyModifiers.fire_rate = 4.0
	DifficultyModifiers.enemy_health = 2.0
	var world: Node2D = _new_world()
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave(0.0, 1.0, 1.0), _new_target(world))
	await physics_frame
	for enemy: Enemy in spawner.get_active_enemies():
		_check(enemy.is_predictive(), "direct value: chance 1 makes every turret predictive")
		_check(is_equal_approx(enemy.get_fire_interval(), TURRET.fire_interval / 4.0), "direct value: fire rate x4")
		_check(enemy.max_health == TURRET.max_health * 2, "direct value: health x2 (%d)" % enemy.max_health)
	spawner.stop_wave()
	world.free()


func _test_predictive_aims_ahead() -> void:
	DifficultyModifiers.reset()
	DifficultyModifiers.predictive_chance = 1.0
	var world: Node2D = _new_world()
	var spawner: WaveSpawner = _new_spawner(world)
	var target: CharacterBody2D = _new_target(world)
	spawner.start_wave(_wave(1.0, 1.0, 1.0), target)
	await physics_frame
	var enemy: Enemy = spawner.get_active_enemies()[0]
	enemy.global_position = Vector2(-400.0, 0.0)
	target.global_position = Vector2.ZERO
	target.velocity = Vector2(0.0, 250.0)
	var aim: Vector2 = enemy._aim_direction(0.0)
	_check(aim.y > 0.1, "a predictive turret aims towards where the ship is going (aim %s)" % aim)
	target.velocity = Vector2.ZERO
	aim = enemy._aim_direction(0.0)
	_check(aim.is_equal_approx(Vector2.RIGHT), "with the ship still it aims straight at it")
	spawner.stop_wave()
	world.free()
