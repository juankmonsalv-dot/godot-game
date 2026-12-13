extends SceneTree
## Automatic checks for the basics: movement, walls, fire rate, bullet hits
## (also at very high speed), pooled enemies not blocking bullets, spawn positions
## and squads appearing whole.
## Run: godot --headless --path game -s res://tests/gameplay/gameplay_basics_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const FLOOR_01: WaveData = preload("res://data/waves/floor_01.tres")
const CHASER_PACK: SquadData = preload("res://data/squads/chaser_pack.tres")
const ESCORT: SquadData = preload("res://data/squads/escort.tres")
const ORBITER_PAIR: SquadData = preload("res://data/squads/orbiter_pair.tres")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_movement_and_walls()
	await _test_fire_rate()
	await _test_bullet_hits(900.0)
	await _test_bullet_hits(20000.0)
	await _test_pooled_enemy_does_not_block()
	_test_spawn_positions()
	await _test_squads_spawn_whole()
	print("Gameplay basics: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _test_movement_and_walls() -> void:
	var world: Node2D = _new_world()
	var arena := Arena.new()
	arena.size = Vector2(800.0, 800.0)
	world.add_child(arena)
	var player: Player = PLAYER_SCENE.instantiate()
	world.add_child(player)
	Input.action_press(&"move_right")
	await _frames(30)
	_check(is_equal_approx(player.velocity.length(), player.move_speed), "reaches move_speed (%.0f)" % player.velocity.length())
	await _frames(120)
	Input.action_release(&"move_right")
	_check(player.global_position.x <= 400.0, "wall stops the ship (x = %.0f)" % player.global_position.x)
	await _frames(30)
	_check(player.velocity.is_zero_approx(), "ship stops when keys are released")
	world.free()


func _test_fire_rate() -> void:
	var world: Node2D = _new_world()
	var player: Player = PLAYER_SCENE.instantiate()
	player.attack_speed = 7.0
	player.projectile_parent = world
	world.add_child(player)
	var shots: Array[int] = [0]
	player.shot_fired.connect(func() -> void: shots[0] += 1)
	var seconds: float = 3.0
	Input.action_press(&"shoot")
	await _frames(int(seconds * Engine.physics_ticks_per_second))
	Input.action_release(&"shoot")
	var expected: int = int(seconds * player.attack_speed)
	_check(absi(shots[0] - expected) <= 1, "fire rate 7/s over 3 s: %d shots (expected %d)" % [shots[0], expected])
	world.free()


func _test_bullet_hits(speed: float) -> void:
	var world: Node2D = _new_world()
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	world.add_child(enemy)
	enemy.activate(CHASER, null, Vector2(400.0, 0.0))
	await _frames(2)
	var hits: Array[int] = [0]
	enemy.died.connect(func(_e: Enemy, by_player: bool) -> void: hits[0] += int(by_player))
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup(Vector2.ZERO, Vector2.RIGHT, speed, 99, 2.0)
	world.add_child(bullet)
	await _frames(70)
	_check(hits[0] == 1, "bullet at %.0f px/s kills the enemy" % speed)
	world.free()


func _test_pooled_enemy_does_not_block() -> void:
	var world: Node2D = _new_world()
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	world.add_child(enemy)
	enemy.activate(CHASER, null, Vector2(200.0, 0.0))
	await _frames(2)
	enemy.despawn()
	await _frames(2)
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup(Vector2.ZERO, Vector2.RIGHT, 900.0, 99, 1.0)
	world.add_child(bullet)
	await _frames(20)
	_check(is_instance_valid(bullet) and bullet.global_position.x > 250.0, "bullet passes through a pooled enemy")
	world.free()


func _test_spawn_positions() -> void:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	target.global_position = Vector2(-1100.0, -1100.0)  # Corner of a 2400 arena.
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 0
	spawner.spawn_bounds = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
	world.add_child(spawner)
	spawner.current_wave = FLOOR_01
	spawner.start_wave(FLOOR_01, target)
	var inside: bool = true
	var far_enough: bool = true
	for i: int in 500:
		var point: Vector2 = spawner.call(&"_pick_spawn_position")
		inside = inside and spawner.spawn_bounds.grow(0.01).has_point(point)
		far_enough = far_enough and point.distance_to(target.global_position) >= FLOOR_01.spawn_radius_min - 0.01
	_check(inside, "spawns stay inside the arena")
	_check(far_enough, "spawns keep their distance from the ship, even in a corner")
	spawner.stop_wave()
	world.free()


## A short floor with fixed and random lines, like the real ones but quick.
func _short_wave() -> WaveData:
	var wave := WaveData.new()
	var fixed := WaveSpawn.new()
	fixed.squad = CHASER_PACK
	fixed.times = 3
	fixed.interval = 0.5
	var random := WaveSpawn.new()
	random.squad_options = [ESCORT, ORBITER_PAIR]
	random.start_time = 0.5
	random.times = 4
	random.interval = 0.4
	wave.spawns = [fixed, random]
	return wave


func _test_squads_spawn_whole() -> void:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var spawner := WaveSpawner.new()
	spawner.spawn_bounds = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
	world.add_child(spawner)
	var squads: Array[int] = [0]
	spawner.squad_spawned.connect(func(_s: SquadData, _p: Vector2) -> void: squads[0] += 1)
	var spawned_size: Array[int] = [0]
	spawner.squad_spawned.connect(func(s: SquadData, _p: Vector2) -> void: spawned_size[0] += s.get_size())
	var wave: WaveData = _short_wave()
	spawner.start_wave(wave, target)
	var expected_squads: int = wave.get_total_squads()
	await create_timer(wave.get_last_spawn_time() + 0.5).timeout
	_check(squads[0] == expected_squads, "a floor drops all its squads (%d of %d)" % [squads[0], expected_squads])
	_check(spawner.alive_count == spawned_size[0], "every squad arrives whole (%d alive, %d spawned)" % [spawner.alive_count, spawned_size[0]])
	spawner.stop_wave()
	world.free()
