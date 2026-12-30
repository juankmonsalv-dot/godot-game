extends SceneTree
## Automatic checks for the attack items: double barrel, rear shot, bounce,
## charged shot, electric arc, laser and orbiting drones, plus a timing run
## with 200 enemies and every attack item at once.
## Run: godot --headless --path game -s res://tests/items/attack_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const TWIN_BARREL: ItemData = preload("res://data/items/twin_barrel.tres")
const REAR_GUARD: ItemData = preload("res://data/items/rear_guard.tres")
const RICOCHET: ItemData = preload("res://data/items/ricochet.tres")
const CAPACITOR: ItemData = preload("res://data/items/capacitor.tres")
const ARC_COIL: ItemData = preload("res://data/items/arc_coil.tres")
const BEAM_EMITTER: ItemData = preload("res://data/items/beam_emitter.tres")
const ORBIT_MISSILES: ItemData = preload("res://data/items/orbit_missiles.tres")
const SPLIT_PRISM: ItemData = preload("res://data/items/split_prism.tres")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_double_barrel_and_rear()
	await _test_bounce()
	await _test_charge()
	await _test_chain()
	await _test_laser()
	await _test_laser_synergies()
	await _test_laser_width_and_barrels()
	await _test_drones()
	await _test_crowd_timing()
	print("Attack items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


## A still enemy with 1 health at `at`; meta "killed" turns true when the player kills it.
func _add_enemy(world: Node2D, at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	world.add_child(enemy)
	enemy.activate(CHASER, null, at)
	enemy.set_meta(&"killed", false)
	enemy.died.connect(func(e: Enemy, by_player: bool) -> void: e.set_meta(&"killed", by_player))
	return enemy


func _bullets(world: Node) -> Array[PlayerProjectile]:
	var bullets: Array[PlayerProjectile] = []
	for child: Node in world.get_children():
		if child is PlayerProjectile and not child.is_queued_for_deletion():
			bullets.append(child)
	return bullets


func _stats() -> ProjectileStats:
	var stats := ProjectileStats.new()
	stats.damage = 99
	stats.lifetime = 2.0
	return stats


func _test_double_barrel_and_rear() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [TWIN_BARREL])
	await _frames(1)
	var volley: Array[Transform2D] = player.get_volley(player.get_projectile_stats())
	var parallel: bool = volley.size() == 2 and volley[0].x.is_equal_approx(volley[1].x)
	var gap: float = volley[0].origin.distance_to(volley[1].origin) if volley.size() == 2 else 0.0
	_check(parallel and is_equal_approx(gap, Player.BARREL_SPACING), "Doble cañón: 2 parallel bullets %.0f px apart" % gap)
	REAR_GUARD.apply_to(player)
	volley = player.get_volley(player.get_projectile_stats())
	var backwards: int = 0
	for shot: Transform2D in volley:
		if shot.x.dot(Vector2.from_angle(player.global_rotation)) < -0.99:
			backwards += 1
	_check(volley.size() == 4 and backwards == 2, "Disparo trasero: every bullet also goes backwards (%d of %d)" % [backwards, volley.size()])
	Input.action_press(&"shoot")
	await _frames(2)
	Input.action_release(&"shoot")
	_check(_bullets(world).size() == 4, "one shot fires the whole volley (%d bullets)" % _bullets(world).size())
	world.free()


func _test_bounce() -> void:
	var world: Node2D = _new_world()
	var arena := Arena.new()
	arena.size = Vector2(400.0, 400.0)
	world.add_child(arena)
	var enemy: Enemy = _add_enemy(world, Vector2(-120.0, 0.0))
	await _frames(2)
	var stats: ProjectileStats = _stats()
	stats.bounces = 1
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup_with_stats(Vector2(100.0, 0.0), Vector2.RIGHT, stats)
	world.add_child(bullet)
	var empty_lane: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	empty_lane.setup_with_stats(Vector2(100.0, -80.0), Vector2.RIGHT, stats)
	world.add_child(empty_lane)
	var plain: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	plain.setup_with_stats(Vector2(100.0, 80.0), Vector2.RIGHT, _stats())
	world.add_child(plain)
	await _frames(20)
	_check(not is_instance_valid(plain), "a plain bullet stops at the wall")
	_check(is_instance_valid(empty_lane) and empty_lane.rotation > 3.0, "Rebote: the bullet turns back at the wall")
	await _frames(25)
	_check(enemy.get_meta(&"killed"), "the bounced bullet hits the enemy behind the ship")
	await _frames(60)
	_check(not is_instance_valid(empty_lane), "after its last bounce the next wall stops it")
	world.free()


func _test_charge() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [CAPACITOR])
	var glow: ChargeGlow = null
	for child: Node in player.get_children():
		if child is ChargeGlow:
			glow = child
	_check(glow != null, "Carga adds its glow to the ship")
	await _frames(2)
	_check(not player.is_shot_charged(), "not charged right away")
	await create_timer(1.6).timeout
	_check(player.is_shot_charged(), "charged after 1.5 s without shooting")
	Input.action_press(&"shoot")
	await create_timer(0.3).timeout
	Input.action_release(&"shoot")
	var damages: Array[float] = []
	var charged_size: float = 0.0
	for bullet: PlayerProjectile in _bullets(world):
		damages.append(bullet._stats.damage)
		if bullet._stats.damage == 150.0:
			charged_size = bullet._stats.size
	_check(damages.count(150.0) == 1 and charged_size > 1.0, "the first shot does x5 damage and is bigger")
	_check(damages.size() >= 2 and damages.count(30.0) == damages.size() - 1, "the next shots are normal again %s" % [damages])
	world.free()


func _test_chain() -> void:
	var world: Node2D = _new_world()
	var first: Enemy = _add_enemy(world, Vector2(200.0, 0.0))
	var near: Enemy = _add_enemy(world, Vector2(200.0, 120.0))
	var next: Enemy = _add_enemy(world, Vector2(300.0, 200.0))
	var far: Enemy = _add_enemy(world, Vector2(200.0, -600.0))
	await _frames(2)
	var stats: ProjectileStats = _stats()
	stats.chain_jumps = 2
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup_with_stats(Vector2.ZERO, Vector2.RIGHT, stats)
	world.add_child(bullet)
	await _frames(15)
	_check(first.get_meta(&"killed"), "the bullet hits the first enemy")
	_check(near.get_meta(&"killed") and next.get_meta(&"killed"), "Cadena eléctrica: the arc jumps twice, enemy to enemy")
	_check(not far.get_meta(&"killed"), "the arc does not reach enemies out of range")
	var flashes: int = 0
	for child: Node in world.get_children():
		if child is ChainLightning:
			flashes += 1
	_check(flashes == 1, "the arc leaves one flash")
	await create_timer(ChainLightning.FADE_TIME + 0.1).timeout
	flashes = 0
	for child: Node in world.get_children():
		if child is ChainLightning:
			flashes += 1
	_check(flashes == 0, "the flash fades away")
	world.free()


func _test_laser() -> void:
	var world: Node2D = _new_world()
	var arena := Arena.new()
	arena.size = Vector2(1400.0, 600.0)
	world.add_child(arena)
	var player: Player = _add_player(world, [BEAM_EMITTER])
	await _frames(1)
	var aim: Vector2 = Vector2.from_angle(player.global_rotation)
	var enemies: Array[Enemy] = []
	for distance: float in [150.0, 250.0, 450.0]:
		enemies.append(_add_enemy(world, aim * distance))
	var beyond_wall: Enemy = _add_enemy(world, aim * 800.0)
	var beam: LaserBeam = null
	for child: Node in player.get_children():
		if child is LaserBeam:
			beam = child
	_check(beam != null and not player.bullet_weapon_enabled, "Láser continuo replaces the bullets")
	await _frames(2)
	Input.action_press(&"shoot")
	await _frames(3)
	var firing: bool = beam != null and beam.is_firing()
	var killed: int = 0
	for enemy: Enemy in enemies:
		if enemy.get_meta(&"killed"):
			killed += 1
	Input.action_release(&"shoot")
	await _frames(1)
	_check(firing and _bullets(world).is_empty(), "holding the button fires a beam and no bullets")
	_check(killed == 3, "the beam burns every enemy along it (%d of 3)" % killed)
	_check(not beyond_wall.get_meta(&"killed"), "the beam stops at the wall")
	_check(beam != null and not beam.is_firing(), "releasing the button turns the beam off")
	world.free()


## Beam width follows damage per second, and a double barrel fires two
## separate beams (not one merged fat beam).
func _test_laser_width_and_barrels() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [BEAM_EMITTER])
	player.damage = 30.0
	player.attack_speed = 3.0
	await _frames(1)
	var beam: LaserBeam = null
	for child: Node in player.get_children():
		if child is LaserBeam:
			beam = child
	Input.action_press(&"shoot")
	await _frames(2)
	var base_width: float = beam.get_width()
	player.damage = 60.0
	await _frames(2)
	var double_width: float = beam.get_width()
	_check(is_equal_approx(double_width, base_width * 2.0),
		"laser width doubles with double damage (%.1f -> %.1f px)" % [base_width, double_width])
	player.damage = 30.0
	TWIN_BARREL.apply_to(player)
	await _frames(2)
	var beams: PackedVector2Array = beam._beams
	var gap: float = beams[0].distance_to(beams[2]) if beams.size() == 4 else 0.0
	_check(beams.size() == 4, "double barrel fires 2 lasers (%d)" % (beams.size() / 2))
	_check(gap >= beam.get_width() * LaserBeam.BARREL_GAP_WIDTHS - 0.01,
		"the 2 lasers sit apart (%.0f px for %.1f px beams)" % [gap, beam.get_width()])
	Input.action_release(&"shoot")
	await _frames(1)
	world.free()


## Laser + Rebote reflects off walls; laser + split shot + electric arc links
## the beam tips with arcs that burn what crosses them.
func _test_laser_synergies() -> void:
	var world: Node2D = _new_world()
	var arena := Arena.new()
	arena.size = Vector2(1000.0, 600.0)
	world.add_child(arena)
	var player: Player = _add_player(world, [BEAM_EMITTER, RICOCHET])
	await _frames(1)
	var beam: LaserBeam = _find_beam(player)
	Input.action_press(&"shoot")
	await _frames(2)
	_check(beam != null and beam._beams.size() >= 4, "Láser + Rebote: the beam reflects off the wall (%d segments)" % (beam._beams.size() / 2))
	Input.action_release(&"shoot")
	await _frames(1)
	world.free()

	world = _new_world()
	player = _add_player(world, [BEAM_EMITTER, SPLIT_PRISM, ARC_COIL])
	await _frames(1)
	beam = _find_beam(player)
	Input.action_press(&"shoot")
	await _frames(2)
	var has_arcs: bool = beam != null and beam._arcs.size() >= 2
	_check(has_arcs, "Láser + Prisma + Cadena: arcs link the beam tips")
	if has_arcs:
		# An enemy on the arc between two tips, off every beam.
		var between: Enemy = _add_enemy(world, beam._arcs[0].lerp(beam._arcs[1], 0.5))
		# Ticks come attack_speed times per second: wait for a few.
		await _frames(40)
		_check(between.get_meta(&"killed"), "the arc burns an enemy between two beams")
	Input.action_release(&"shoot")
	await _frames(1)
	world.free()


func _find_beam(player: Player) -> LaserBeam:
	for child: Node in player.get_children():
		if child is LaserBeam:
			return child
	return null


func _test_drones() -> void:
	var world: Node2D = _new_world()
	var player: Player = _add_player(world, [ORBIT_MISSILES])
	var enemy: Enemy = _add_enemy(world, Vector2(-260.0, 180.0))
	var far: Enemy = _add_enemy(world, Vector2(2000.0, 0.0))
	var drones: OrbitDrones = null
	for child: Node in player.get_children():
		if child is OrbitDrones:
			drones = child
	_check(drones != null, "Misiles en órbita adds the drones")
	await create_timer(2.0).timeout
	_check(enemy.get_meta(&"killed"), "the drones shoot an enemy in range without the ship shooting")
	_check(not far.get_meta(&"killed"), "they ignore enemies out of range")
	world.free()


## Every attack item at once against 200 enemies. Prints the average physics
## frame time; fails only if it is far beyond a 60 fps budget.
func _test_crowd_timing() -> void:
	var world: Node2D = _new_world()
	var arena := Arena.new()
	arena.size = Vector2(2400.0, 1600.0)
	world.add_child(arena)
	var player: Player = _add_player(world, [TWIN_BARREL, REAR_GUARD, RICOCHET, ARC_COIL, ORBIT_MISSILES])
	player.max_hp = 9999
	player.heal(9999)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var enemies: Array[Enemy] = []
	for i: int in 200:
		var enemy: Enemy = _add_enemy(world, Vector2(rng.randf_range(-1100.0, 1100.0), rng.randf_range(-750.0, 750.0)))
		enemy.max_health = 1000000
		enemy.health = 1000000
		enemies.append(enemy)
	await _frames(2)
	Input.action_press(&"shoot")
	var bullet_frames: float = await _average_physics_ms(180)
	Input.action_release(&"shoot")
	BEAM_EMITTER.apply_to(player)
	Input.action_press(&"shoot")
	var laser_frames: float = await _average_physics_ms(180)
	Input.action_release(&"shoot")
	print("  info physics frame with 200 enemies: bullets %.2f ms, laser %.2f ms, %d bullets alive" % [bullet_frames, laser_frames, _bullets(world).size()])
	_check(bullet_frames < 16.0 and laser_frames < 16.0, "200 enemies with every attack item stay within a 60 fps frame")
	world.free()


## Average time the engine spent on physics per frame, in milliseconds.
func _average_physics_ms(count: int) -> float:
	var total: float = 0.0
	for i: int in count:
		await physics_frame
		total += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	return total / count * 1000.0
