extends SceneTree
## Automatic checks for the second enemy batch and the variants (affixes):
## sweepers' beam, linkers' fence, phasers' ghost spells, bulwarks' front
## guard, missile pods, tracers' trail, magnets' pull, Overcharged, Kamikaze
## and Titan, the new squads, and a 200-enemy load with every new type.
## Run: godot --headless --path game -s res://tests/gameplay/enemy_variants_test.gd
## Exits with code 1 if any check fails.

const DUMMY: GDScript = preload("res://tests/gameplay/damage_dummy.gd")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const ORBITER: EnemyData = preload("res://data/enemies/orbiter.tres")
const CHARGER: EnemyData = preload("res://data/enemies/charger.tres")
const SNIPER: EnemyData = preload("res://data/enemies/sniper.tres")
const SPIRAL_TURRET: EnemyData = preload("res://data/enemies/spiral_turret.tres")
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")
const BLINKER: EnemyData = preload("res://data/enemies/blinker.tres")
const BOMBER: EnemyData = preload("res://data/enemies/bomber.tres")
const SWEEPER: EnemyData = preload("res://data/enemies/sweeper.tres")
const LINKER: EnemyData = preload("res://data/enemies/linker.tres")
const PHASER: EnemyData = preload("res://data/enemies/phaser.tres")
const BULWARK: EnemyData = preload("res://data/enemies/bulwark.tres")
const MISSILE_POD: EnemyData = preload("res://data/enemies/missile_pod.tres")
const MISSILE: EnemyData = preload("res://data/enemies/missile.tres")
const TRACER: EnemyData = preload("res://data/enemies/tracer.tres")
const MAGNET: EnemyData = preload("res://data/enemies/magnet.tres")
const OVERCHARGED: EnemyAffix = preload("res://data/enemies/affixes/overcharged.tres")
const KAMIKAZE: EnemyAffix = preload("res://data/enemies/affixes/kamikaze.tres")
const TITAN: EnemyAffix = preload("res://data/enemies/affixes/titan.tres")
const NEW_SQUADS: PackedStringArray = [
	"sweeper_pair", "sweeper_cover", "linker_fence", "phaser_pack", "bulwark_line",
	"missile_battery", "tracer_trio", "magnet_trap", "phantom_mix", "overcharged_pack",
	"kamikaze_wing", "titan_charger", "overcharged_snipers",
]
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
const LOAD_COUNT: int = 200

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_squads()
	await _test_overcharged()
	await _test_titan()
	await _test_kamikaze()
	await _test_sweeper_beam()
	await _test_linker_fence()
	await _test_phaser()
	await _test_bulwark_guard()
	await _test_missile_pod()
	await _test_tracer_trail()
	await _test_magnet_pull()
	await _test_load()
	print("Enemy variants: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _new_spawner(world: Node2D) -> WaveSpawner:
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 4
	spawner.spawn_bounds = ARENA_BOUNDS
	spawner.rng_seed = 7
	world.add_child(spawner)
	return spawner


func _new_target(world: Node2D, at: Vector2 = Vector2.ZERO) -> Node2D:
	var target: Node2D = DUMMY.new()
	target.position = at
	world.add_child(target)
	return target


func _wave_of(enemy_data: EnemyData, count: int = 1, affix: EnemyAffix = null) -> WaveData:
	var member := SquadMember.new()
	member.enemy = enemy_data
	member.count = count
	member.affix = affix
	var squad := SquadData.new()
	squad.members.append(member)
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	return wave


func _active_enemies(spawner: WaveSpawner, of_type: EnemyData = null) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for child: Node in spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active and (of_type == null or enemy.data == of_type):
			result.append(enemy)
	return result


func _first(spawner: WaveSpawner, of_type: EnemyData) -> Enemy:
	var found: Array[Enemy] = _active_enemies(spawner, of_type)
	return found[0] if not found.is_empty() else null


func _test_squads() -> void:
	var loaded: int = 0
	for squad_id: String in NEW_SQUADS:
		var squad: SquadData = load("res://data/squads/%s.tres" % squad_id) as SquadData
		if squad != null and squad.get_size() > 0 and squad.id == StringName(squad_id):
			loaded += 1
	_check(loaded == NEW_SQUADS.size(), "the %d new squads load with members (%d)" % [NEW_SQUADS.size(), loaded])
	var wave := WaveData.new()
	var rng := RandomNumberGenerator.new()
	_check(wave.roll_affix(rng) == null, "a floor without affix_chance never rolls a variant")
	wave.affix_chance = 1.0
	wave.affixes = [OVERCHARGED, KAMIKAZE]
	var rolled: EnemyAffix = wave.roll_affix(rng)
	_check(rolled == OVERCHARGED or rolled == KAMIKAZE, "with affix_chance 1 every enemy rolls one of the floor's variants")


func _test_overcharged() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	var wave: WaveData = _wave_of(CHASER, 1)
	wave.spawns.append(_wave_of(CHASER, 1, OVERCHARGED).spawns[0])
	spawner.start_wave(wave, target)
	var chasers: Array[Enemy] = _active_enemies(spawner, CHASER)
	var plain: Enemy = chasers[0] if chasers[0].affix == null else chasers[1]
	var charged: Enemy = chasers[1] if plain == chasers[0] else chasers[0]
	plain.global_position = Vector2(-900.0, 0.0)
	charged.global_position = Vector2(900.0, 0.0)
	await _seconds(1.0)
	var plain_moved: float = 900.0 - absf(plain.global_position.x)
	var charged_moved: float = 900.0 - absf(charged.global_position.x)
	_check(charged.affix == OVERCHARGED, "a squad line can force a variant")
	_check(charged_moved > plain_moved * 1.4, "an Overcharged chaser is faster (%.0f vs %.0f px/s)" % [charged_moved, plain_moved])
	spawner.stop_wave()
	world.free()


func _test_titan() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(CHASER, 1, TITAN), target)
	var titan: Enemy = _first(spawner, CHASER)
	_check(titan.max_health == ceili(CHASER.max_health * TITAN.health_multiplier), "a Titan has %.0f× health (%d)" % [TITAN.health_multiplier, titan.max_health])
	var shape: CircleShape2D = titan.get_node("CollisionShape2D").shape as CircleShape2D
	_check(is_equal_approx(shape.radius, CHASER.radius * TITAN.size_multiplier), "and a bigger hitbox (%.0f px)" % shape.radius)
	spawner.stop_wave()
	# The same pooled node comes back plain, with its normal size.
	spawner.start_wave(_wave_of(CHASER, 1), target)
	var plain: Enemy = _first(spawner, CHASER)
	shape = plain.get_node("CollisionShape2D").shape as CircleShape2D
	_check(plain.affix == null and is_equal_approx(shape.radius, CHASER.radius), "a reused enemy loses the variant")
	spawner.stop_wave()
	world.free()


func _test_kamikaze() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(CHASER, 3, KAMIKAZE), target)  # A third one keeps the wave going.
	var divers: Array[Enemy] = _active_enemies(spawner, CHASER)
	divers[0].global_position = Vector2(1000.0, 0.0)
	divers[1].global_position = Vector2(-1000.0, 0.0)
	divers[2].global_position = Vector2(0.0, 1000.0)
	await _seconds(0.25)
	var early: Vector2 = divers[0].global_position
	await _seconds(0.25)
	var early_speed: float = early.distance_to(divers[0].global_position) / 0.25
	await _seconds(KAMIKAZE.kamikaze_ramp_time)
	var late: Vector2 = divers[0].global_position
	await _seconds(0.25)
	var late_speed: float = late.distance_to(divers[0].global_position) / 0.25
	_check(late_speed > early_speed * 1.5, "a Kamikaze speeds up as it dives (%.0f → %.0f px/s)" % [early_speed, late_speed])
	divers[0].take_damage(9999)
	_check(spawner.get_projectile_count() == KAMIKAZE.kamikaze_burst_count, "and explodes into %d bullets when shot down" % KAMIKAZE.kamikaze_burst_count)
	spawner.get_node("EnemyProjectiles").call(&"clear")
	divers[1].call(&"_on_contact", target)
	_check(target.damage_taken == CHASER.contact_damage + KAMIKAZE.contact_damage_bonus, "it hits harder on impact (%d)" % target.damage_taken)
	_check(spawner.get_projectile_count() == KAMIKAZE.kamikaze_burst_count, "and also explodes on impact")
	spawner.stop_wave()
	world.free()


func _test_sweeper_beam() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(SWEEPER), target)
	var sweeper: Enemy = _first(spawner, SWEEPER)
	sweeper.global_position = Vector2(SWEEPER.preferred_distance, 0.0)
	await _seconds(SWEEPER.fire_interval * 1.2 + SWEEPER.fire_windup + 0.3)
	_check(target.damage_taken > 0, "the sweeper's beam hits a ship standing on its line")
	_check(spawner.get_projectile_count() == 0, "and fires no bullets")
	spawner.stop_wave()
	world.free()


func _test_linker_fence() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(LINKER, 2), target)
	var linkers: Array[Enemy] = _active_enemies(spawner, LINKER)
	linkers[0].global_position = Vector2(-150.0, 0.0)
	linkers[1].global_position = Vector2(150.0, 0.0)
	await _seconds(0.6)
	_check(linkers[0].get_partner() == linkers[1] and linkers[1].get_partner() == linkers[0], "two linkers pair up")
	target.global_position = (linkers[0].global_position + linkers[1].global_position) * 0.5
	await _frames(3)
	_check(target.damage_taken > 0, "the fence between them hurts the ship")
	linkers[0].take_damage(9999)
	_check(linkers[1].get_partner() == null, "killing one breaks the fence")
	spawner.stop_wave()
	world.free()


func _test_phaser() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(PHASER), target)
	var phaser: Enemy = _first(spawner, PHASER)
	phaser.global_position = Vector2(1000.0, 0.0)
	var waited: float = 0.0
	while not phaser.is_ghost() and waited < PHASER.phase_solid_time + 0.5:
		await _frames(1)
		waited += 1.0 / Engine.physics_ticks_per_second
	await _frames(1)
	_check(phaser.is_ghost() and phaser.collision_layer == 0, "the phaser turns into a ghost off the enemies layer")
	phaser.take_damage(9999)
	_check(phaser.is_active, "bullets cannot hurt a ghost")
	await _seconds(PHASER.phase_ghost_time + 0.1)
	_check(not phaser.is_ghost() and phaser.collision_layer == 2, "then it is solid again")
	phaser.take_damage(9999)
	_check(not phaser.is_active, "and can be shot down")
	spawner.stop_wave()
	world.free()


func _test_bulwark_guard() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(BULWARK), target)
	var bulwark: Enemy = _first(spawner, BULWARK)
	bulwark.global_position = Vector2(400.0, 0.0)
	bulwark.rotation = PI  # Facing the ship.
	bulwark.take_damage(3)
	_check(bulwark.health == bulwark.max_health, "the bulwark blocks hits while facing the ship")
	target.global_position = Vector2(800.0, 0.0)  # Behind it.
	bulwark.take_damage(3)
	_check(bulwark.health == bulwark.max_health - 3, "but takes them from behind")
	await _frames(2)
	var before: float = bulwark.rotation
	await _seconds(0.5)
	var turned: float = absf(angle_difference(before, bulwark.rotation))
	_check(turned <= BULWARK.turn_rate * 0.55, "and turns slowly, so the ship can stay behind it (%.2f rad in 0.5 s)" % turned)
	_test_guard_break(bulwark, target)
	spawner.stop_wave()
	world.free()


## Enough damage breaks the front guard; it comes back if the enemy survives.
func _test_guard_break(enemy: Enemy, target: Node2D) -> void:
	enemy.set_physics_process(false)  # Time moves only through the abilities.
	target.global_position = enemy.global_position + Vector2.from_angle(enemy.rotation) * 300.0
	enemy._abilities.update(enemy.data.guard_recharge_time)
	var health: int = enemy.health
	var limit: float = float(enemy.max_health) * enemy.data.guard_strength
	enemy.take_damage(limit * 0.6)
	_check(not enemy.is_guard_broken() and enemy.health == health, "the front guard holds a moderate hit")
	enemy._abilities.update(enemy.data.guard_recharge_time + 0.1)
	enemy.take_damage(limit * 0.6)
	_check(not enemy.is_guard_broken(), "a worn guard repairs after a while without hits")
	enemy.take_damage(limit * 0.6)
	_check(enemy.is_guard_broken() and enemy.health == health, "heavy damage breaks it (that hit is blocked)")
	enemy.take_damage(2)
	_check(enemy.health == health - 2, "with the guard broken, frontal hits hurt")
	enemy._abilities.update(enemy.data.guard_recharge_time * 0.5)
	enemy.take_damage(2)
	_check(enemy.health == health - 4, "hits do not bring it back early")
	enemy._abilities.update(enemy.data.guard_recharge_time * 0.5 + 0.1)
	_check(not enemy.is_guard_broken(), "the guard comes back after guard_recharge_time")
	enemy.take_damage(2)
	_check(enemy.health == health - 4, "and blocks again")


func _test_missile_pod() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(MISSILE_POD), target)
	await _seconds(MISSILE_POD.spawn_interval + 0.2)
	var missiles: Array[Enemy] = _active_enemies(spawner, MISSILE)
	_check(missiles.size() >= MISSILE_POD.spawn_count, "the pod launches missiles (%d)" % missiles.size())
	_check(spawner.alive_count == 1 + missiles.size(), "they count for the wave")
	_first(spawner, MISSILE_POD).take_damage(9999)
	await _seconds(MISSILE.lifetime + 0.2)
	_check(_active_enemies(spawner, MISSILE).is_empty(), "missiles burn out on their own")
	spawner.stop_wave()
	world.free()


func _test_tracer_trail() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world, Vector2(0.0, 400.0))
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(TRACER), target)
	var tracer: Enemy = _first(spawner, TRACER)
	tracer.global_position = Vector2(-500.0, 0.0)
	var start: Vector2 = tracer.global_position
	await _seconds(0.5)
	var moved: Vector2 = tracer.global_position - start
	_check(absf(moved.x) < 0.5 or absf(moved.y) < 0.5, "the tracer runs along one axis (%s)" % moved)
	# Put the ship on a piece of trail laid a moment ago.
	target.global_position = start.lerp(tracer.global_position, 0.3)
	await _frames(2)
	_check(target.damage_taken > 0, "its trail hurts the ship")
	spawner.stop_wave()
	world.free()


func _test_magnet_pull() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(MAGNET), target)
	var magnet: Enemy = _first(spawner, MAGNET)
	magnet.global_position = Vector2(300.0, 0.0)
	await _frames(1)
	_check(GravityField.well_count == 1, "a magnet adds a gravity well")
	var pull: Vector2 = GravityField.pull_at(Vector2.ZERO)
	_check(pull.x > 0.0 and absf(pull.y) < 1.0, "that pulls the ship towards it (%.0f px/s)" % pull.x)
	_check(not GravityField.is_swallowed(magnet.global_position), "but never swallows anything")
	magnet.take_damage(9999)
	_check(GravityField.well_count == 0, "and goes away with it")
	spawner.stop_wave()
	world.free()


## 200 enemies of every new type and variant at once, nobody dying. Physics
## time is compared with 200 of the first batch on the same machine, so the
## check does not depend on how fast the computer is.
func _test_load() -> void:
	var old_types: Array[EnemyData] = [CHASER, ORBITER, CHARGER, SNIPER, SPIRAL_TURRET, WARDEN, BLINKER, BOMBER]
	var baseline: float = await _measure_load(func(wave: WaveData) -> void:
		for enemy_data: EnemyData in old_types:
			wave.spawns.append(_wave_of(enemy_data, LOAD_COUNT / old_types.size()).spawns[0]))
	var types: Array[EnemyData] = [CHASER, SWEEPER, LINKER, PHASER, BULWARK, MISSILE_POD, TRACER, MAGNET]
	var mixed: float = await _measure_load(func(wave: WaveData) -> void:
		var per_type: int = LOAD_COUNT / types.size()
		for enemy_data: EnemyData in types:
			wave.spawns.append(_wave_of(enemy_data, per_type).spawns[0])
		# Chasers again as each variant, so all three are in the mix.
		for affix: EnemyAffix in [OVERCHARGED, KAMIKAZE, TITAN]:
			wave.spawns.append(_wave_of(CHASER, 8, affix).spawns[0]))
	# A generous margin: on a shared cloud CPU a transient stall can hit either
	# measurement alone and skew their ratio, even though neither moved much.
	_check(mixed < baseline * 4.0 + 8.0, "~200 new enemies stay in the same range as 200 of the first batch (%.2f vs %.2f ms)" % [mixed, baseline])


## Best-of-3 average physics milliseconds per frame with the wave that `fill`
## builds. Best-of-N (not a plain average) so a transient stall on this shared
## machine, which only ever makes a chunk slower, cannot skew the result.
func _measure_load(fill: Callable) -> float:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	var wave := WaveData.new()
	fill.call(wave)
	wave.spawn_radius_min = 700.0
	wave.spawn_radius_max = 1000.0
	spawner.start_wave(wave, target)
	await _seconds(1.0)
	var chunk_frames: int = 40
	var best_ms: float = INF
	for chunk: int in 3:
		var total: float = 0.0
		for i: int in chunk_frames:
			await physics_frame
			total += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		best_ms = minf(best_ms, total / float(chunk_frames) * 1000.0)
	print("       %d enemies, %d bullets: %.2f ms of physics per frame (best of 3)" % [
		spawner.alive_count, spawner.get_projectile_count(), best_ms])
	spawner.stop_wave()
	world.free()
	return best_ms
