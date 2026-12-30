extends SceneTree
## Automatic checks for the larger enemy roster and the 20-floor run:
## chargers dash along their warning line, bombers burst on death, wardens'
## shields absorb and recharge, blinkers teleport next to the ship, snipers
## fire along the line they locked, mine layers and carriers drop enemies that
## count for the wave, mines expire, medics heal, floor multipliers apply and
## random squad lines vary. Also checks the 20 floors: 3 stages, a boss closing
## each stage, 60-90 s timelines and every line with squads to pick.
## Run: godot --headless --path game -s res://tests/gameplay/enemy_roster_test.gd
## Exits with code 1 if any check fails.

const CHARGER: EnemyData = preload("res://data/enemies/charger.tres")
const BOMBER: EnemyData = preload("res://data/enemies/bomber.tres")
const WARDEN: EnemyData = preload("res://data/enemies/warden.tres")
const BLINKER: EnemyData = preload("res://data/enemies/blinker.tres")
const SNIPER: EnemyData = preload("res://data/enemies/sniper.tres")
const MINE: EnemyData = preload("res://data/enemies/mine.tres")
const MINE_LAYER: EnemyData = preload("res://data/enemies/mine_layer.tres")
const CARRIER: EnemyData = preload("res://data/enemies/carrier.tres")
const MEDIC: EnemyData = preload("res://data/enemies/medic.tres")
const SPIRAL_TURRET: EnemyData = preload("res://data/enemies/spiral_turret.tres")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const ESCORT: SquadData = preload("res://data/squads/escort.tres")
const ORBITER_PAIR: SquadData = preload("res://data/squads/orbiter_pair.tres")
const CHASER_SWARM: SquadData = preload("res://data/squads/chaser_swarm.tres")
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
const FLOOR_COUNT: int = 20
const BOSS_FLOORS: Array[int] = [7, 14, 20]

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_floors()
	_test_random_lines()
	await _test_charger_dashes()
	await _test_bomber_bursts()
	await _test_warden_shield()
	await _test_blinker_teleports()
	await _test_sniper_locks_aim()
	await _test_spiral_turret()
	await _test_mines()
	await _test_carrier_spawns()
	await _test_medic_heals()
	await _test_floor_multipliers()
	print("Enemy roster: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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
	spawner.rng_seed = 11
	world.add_child(spawner)
	return spawner


func _new_target(world: Node2D, at: Vector2 = Vector2.ZERO) -> Node2D:
	var target := Node2D.new()
	target.position = at
	world.add_child(target)
	return target


## A floor that brings `count` of one enemy right away.
func _wave_of(enemy_data: EnemyData, count: int = 1) -> WaveData:
	var member := SquadMember.new()
	member.enemy = enemy_data
	member.count = count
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


func _test_floors() -> void:
	var stages_ok: bool = true
	var lengths_ok: bool = true
	var lines_ok: bool = true
	var bosses_ok: bool = true
	var random_lines: int = 0
	var previous_stage: int = 1
	var previous_health: float = 0.0
	var multipliers_grow: bool = true
	var previous_damage: float = 0.0
	for n: int in range(1, FLOOR_COUNT + 1):
		var path: String = "res://data/waves/floor_%02d.tres" % n
		if not ResourceLoader.exists(path):
			_check(false, "floor %d exists" % n)
			return
		var wave: WaveData = load(path)
		stages_ok = stages_ok and wave.stage >= previous_stage and wave.stage - previous_stage <= 1
		previous_stage = wave.stage
		multipliers_grow = multipliers_grow and wave.enemy_health_multiplier >= previous_health
		previous_health = wave.enemy_health_multiplier
		multipliers_grow = multipliers_grow and wave.enemy_damage_multiplier >= previous_damage
		previous_damage = wave.enemy_damage_multiplier
		var last: float = wave.get_last_spawn_time()
		# Regular floors last 20-30 s: squads for 10-20 s, the rest is cleanup.
		# Boss floors send support squads for most of the 90+ s fight.
		if n in BOSS_FLOORS:
			lengths_ok = lengths_ok and last >= 45.0 and last <= 90.0
		else:
			lengths_ok = lengths_ok and last >= 10.0 and last <= 20.0
		for spawn: WaveSpawn in wave.spawns:
			lines_ok = lines_ok and spawn.has_squads()
			if spawn.get_choices().size() > 1:
				random_lines += 1
		var should_have_boss: bool = n in BOSS_FLOORS
		bosses_ok = bosses_ok and wave.has_boss() == should_have_boss
		if should_have_boss:
			var next_path: String = "res://data/waves/floor_%02d.tres" % (n + 1)
			if ResourceLoader.exists(next_path):
				bosses_ok = bosses_ok and (load(next_path) as WaveData).stage == wave.stage + 1
	var last_wave: WaveData = load("res://data/waves/floor_%02d.tres" % FLOOR_COUNT)
	_check(stages_ok and last_wave.stage == 3, "20 floors in 3 stages, in order")
	_check(bosses_ok, "a boss closes each stage (floors 7, 14 and 20)")
	_check(lengths_ok, "regular floors send squads for 10-20 s, boss floors for 45-90 s")
	_check(lines_ok, "every floor line has squads to bring")
	_check(random_lines >= 40, "floors pick between squads at random (%d random lines)" % random_lines)
	_check(multipliers_grow, "enemies never get weaker or softer-hitting from one floor to the next")


func _test_random_lines() -> void:
	var spawn := WaveSpawn.new()
	spawn.squad_options = [ESCORT, ORBITER_PAIR, CHASER_SWARM]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen: Dictionary = {}
	for i: int in 60:
		seen[spawn.pick_squad(rng)] = true
	_check(seen.size() == 3, "a random line brings each of its squads over time (%d of 3)" % seen.size())
	_check(spawn.get_total_enemies() == roundi((3.0 + 2.0 + 10.0) / 3.0), "a random line counts its average squad size")


func _test_charger_dashes() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(CHARGER), target)
	var charger: Enemy = _first(spawner, CHARGER)
	charger.global_position = Vector2(300.0, 0.0)
	await _frames(2)
	_check(charger.get(&"_dash_state") == Enemy.DashState.WINDUP, "a charger in range stops and marks its line")
	var before: Vector2 = charger.global_position
	await _seconds(CHARGER.dash_windup * 0.5)
	_check(charger.global_position.is_equal_approx(before), "it stands still while warning")
	target.position = Vector2(0.0, 400.0)  # The ship sidesteps.
	await _seconds(CHARGER.dash_windup * 0.5 + 0.25)
	var moved: Vector2 = charger.global_position - before
	_check(moved.length() > 150.0 and absf(moved.y) < 1.0, "then charges fast along the locked line (%.0f px)" % moved.length())
	spawner.stop_wave()
	world.free()


func _test_bomber_bursts() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(BOMBER, 2), target)
	var bombers: Array[Enemy] = _active_enemies(spawner, BOMBER)
	bombers[0].take_damage(99)
	_check(spawner.get_projectile_count() == BOMBER.death_burst_count, "a bomber shot down bursts into %d bullets" % BOMBER.death_burst_count)
	spawner.get_node("EnemyProjectiles").call(&"clear")
	bombers[1].call(&"_on_contact", target)
	_check(spawner.get_projectile_count() == 0, "a bomber that rams the ship does not burst")
	spawner.stop_wave()
	world.free()


func _test_warden_shield() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(WARDEN), target)
	var warden: Enemy = _first(spawner, WARDEN)
	warden.global_position = Vector2(900.0, 0.0)
	warden.take_damage(WARDEN.shield_max - 1)
	_check(warden.health == WARDEN.max_health and warden.shield == 1, "the warden's shield takes hits first")
	warden.take_damage(2)
	_check(warden.shield == 0 and warden.health == WARDEN.max_health - 1, "damage past the shield reaches its health")
	await _seconds(WARDEN.shield_regen_delay * 0.5)
	_check(warden.shield == 0, "the shield waits before recharging")
	await _seconds(WARDEN.shield_regen_delay * 0.5 + float(WARDEN.shield_max) / WARDEN.shield_regen_rate + 0.3)
	_check(warden.shield == WARDEN.shield_max, "then recharges fully if left alone")
	spawner.stop_wave()
	world.free()


func _test_blinker_teleports() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(BLINKER), target)
	var blinker: Enemy = _first(spawner, BLINKER)
	blinker.global_position = Vector2(800.0, 0.0)
	blinker.set(&"_blink_timer", BLINKER.blink_windup + 0.05)
	await _seconds(0.1)
	_check(blinker.get(&"_is_blink_marked"), "a blinker marks where it will appear")
	var mark: Vector2 = blinker.get(&"_blink_destination")
	_check(absf(mark.distance_to(target.global_position) - BLINKER.blink_distance) < 1.0, "the mark is next to the ship")
	await _seconds(BLINKER.blink_windup)
	_check(blinker.global_position.is_equal_approx(mark), "then it appears on the mark")
	spawner.stop_wave()
	world.free()


func _test_sniper_locks_aim() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(SNIPER), target)
	var sniper: Enemy = _first(spawner, SNIPER)
	sniper.global_position = Vector2(-SNIPER.preferred_distance, 0.0)
	sniper.set(&"_fire_cooldown", SNIPER.fire_windup + 0.05)
	await _seconds(0.1)
	_check(sniper.get(&"_is_charging"), "a sniper glows and shows its aim line before firing")
	var locked: Vector2 = sniper.get(&"_aim")
	target.position = Vector2(0.0, 300.0)  # The ship moves out of the line.
	await _seconds(SNIPER.fire_windup)
	_check(spawner.get_projectile_count() == 1, "then fires one fast bullet")
	_check((sniper.get(&"_aim") as Vector2).is_equal_approx(locked), "along the line it locked, not at the ship's new spot")
	spawner.stop_wave()
	world.free()


func _test_spiral_turret() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(SPIRAL_TURRET), target)
	var turret: Enemy = _first(spawner, SPIRAL_TURRET)
	turret.global_position = Vector2(400.0, 0.0)
	await _seconds(SPIRAL_TURRET.fire_interval * 2.0 + 0.1)
	var start: Vector2 = turret.global_position
	await _seconds(SPIRAL_TURRET.fire_interval * 3.0)
	_check(turret.global_position.is_equal_approx(start), "the spiral turret stays in place")
	_check(spawner.get_projectile_count() >= SPIRAL_TURRET.burst_count * 3, "and keeps firing rings (%d bullets)" % spawner.get_projectile_count())
	spawner.stop_wave()
	world.free()


func _test_mines() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(MINE_LAYER), target)
	var layer: Enemy = _first(spawner, MINE_LAYER)
	layer.set(&"_spawn_timer", 0.01)
	await _frames(3)
	var mines: Array[Enemy] = _active_enemies(spawner, MINE)
	_check(mines.size() == 1 and spawner.alive_count == 2, "a mine layer drops mines that count for the wave")
	if mines.is_empty():
		spawner.stop_wave()
		world.free()
		return
	var mine: Enemy = mines[0]
	var spot: Vector2 = mine.global_position
	await _seconds(0.5)
	_check(mine.global_position.is_equal_approx(spot), "mines stay where they were dropped")
	mine.set(&"_life_left", 0.05)
	var killed: Array[bool] = [true]
	spawner.enemy_died.connect(func(d: EnemyData, _p: Vector2, by_player: bool) -> void:
		if d == MINE:
			killed[0] = by_player)
	await _seconds(0.2)
	_check(not mine.is_active and not killed[0], "mines vanish on their own after a while (not a kill)")
	layer.take_damage(99)
	await _frames(2)
	# More mines may have dropped meanwhile; clear them and the wave must end.
	for other: Enemy in _active_enemies(spawner, MINE):
		other.take_damage(99)
	_check(not spawner.is_running, "the wave ends when the layer and its mines are gone")
	spawner.stop_wave()
	world.free()


func _test_carrier_spawns() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_wave_of(CARRIER), target)
	var carrier: Enemy = _first(spawner, CARRIER)
	var launched: int = 0
	for i: int in 8:
		carrier.set(&"_spawn_timer", 0.01)
		await _frames(2)
	launched = _active_enemies(spawner, CHASER).size()
	_check(launched == CARRIER.spawn_limit, "a carrier launches chasers up to its limit (%d of %d)" % [launched, CARRIER.spawn_limit])
	_check(spawner.alive_count == launched + 1, "its chasers count for the wave")
	spawner.stop_wave()
	world.free()


func _test_medic_heals() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world, Vector2(2000.0, 2000.0))
	var spawner: WaveSpawner = _new_spawner(world)
	var wave: WaveData = _wave_of(MEDIC)
	var member := SquadMember.new()
	member.enemy = WARDEN
	member.count = 2
	wave.spawns[0].squad.members.append(member)
	spawner.start_wave(wave, target)
	var medic: Enemy = _first(spawner, MEDIC)
	var wardens: Array[Enemy] = _active_enemies(spawner, WARDEN)
	wardens[0].global_position = medic.global_position + Vector2(60.0, 0.0)
	wardens[1].global_position = medic.global_position + Vector2(MEDIC.heal_radius + 200.0, 0.0)
	for warden: Enemy in wardens:
		warden.shield = 0
		warden.health = 1
	medic.set(&"_heal_timer", 0.01)
	await _frames(2)
	_check(wardens[0].health == 1 + MEDIC.heal_amount, "a medic heals enemies close to it")
	_check(wardens[1].health == 1, "but not those out of its reach")
	medic.set(&"_heal_timer", 0.01)
	wardens[0].health = WARDEN.max_health
	await _frames(2)
	_check(wardens[0].health == WARDEN.max_health, "never above their starting health")
	spawner.stop_wave()
	world.free()


func _test_floor_multipliers() -> void:
	var world: Node2D = _new_world()
	var target: Node2D = _new_target(world)
	var spawner: WaveSpawner = _new_spawner(world)
	var wave: WaveData = _wave_of(WARDEN)
	wave.enemy_health_multiplier = 2.0
	wave.enemy_speed_multiplier = 1.5
	wave.enemy_damage_multiplier = 1.6
	spawner.start_wave(wave, target)
	var warden: Enemy = _first(spawner, WARDEN)
	_check(warden.max_health == WARDEN.max_health * 2 and warden.health == warden.max_health, "later floors bring tougher enemies")
	_check(warden.get_scaled_damage(60) == 120 and warden.get_scaled_damage(120) == 180 and warden.get_scaled_damage(0) == 0,
			"that hit harder (60 -> 120, 120 -> 180, harmless stays harmless)")
	warden.global_position = Vector2(900.0, 0.0)
	await _frames(1)
	var start: Vector2 = warden.global_position
	await _seconds(1.0)
	var speed: float = start.distance_to(warden.global_position)
	_check(absf(speed - WARDEN.speed * 1.5) < WARDEN.speed * 0.1, "and faster ones (%.0f px/s)" % speed)
	spawner.stop_wave()
	world.free()
