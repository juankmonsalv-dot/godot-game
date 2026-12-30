extends SceneTree
## Automatic checks for bosses: shared health and phases, the boss bar, the
## mother leech splitting 1 → 2 → 4 with its health shared, telegraphed charges
## and brood, the fortress shield, fans and spiral, and the spawner ending the
## floor when the boss falls.
## Run: godot --headless --path game -s res://tests/bosses/bosses_test.gd
## Exits with code 1 if any check fails.

const MOTHER_LEECH: Resource = preload("res://data/bosses/mother_leech.tres")
const FORTRESS: Resource = preload("res://data/bosses/fortress.tres")
const CHASER_TRIO: SquadData = preload("res://data/squads/chaser_trio.tres")
const BOSS_BAR_SCENE: PackedScene = preload("res://ui/hud/boss_bar.tscn")
const ITEM_POOL: ItemPool = preload("res://data/items/item_pool.tres")
const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_data()
	_test_rare_items()
	await _test_mother_leech_splits()
	await _test_mother_leech_on_minimap()
	await _test_mother_leech_attacks()
	await _test_fortress_shield_and_phases()
	await _test_fortress_scaled_health_can_die()
	await _test_fortress_attacks_are_telegraphed()
	await _test_boss_ends_floor()
	await _test_stop_wave_removes_boss()
	await _test_late_boss_keeps_floor_open()
	await _test_boss_bar()
	print("Bosses: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _new_world() -> Node2D:
	for child: Node in root.get_children():
		if child is Node2D:
			child.queue_free()
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	return world


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _seconds(value: float) -> void:
	await _frames(int(value * Engine.physics_ticks_per_second))


## A copy of the boss data with a short intro, so tests run fast.
func _quick(boss_data: Resource) -> BossData:
	var copy: BossData = boss_data.duplicate()
	copy.intro_time = 0.1
	return copy


func _boss_wave(boss_data: BossData, squad: SquadData = null) -> WaveData:
	var wave := WaveData.new()
	wave.boss = boss_data
	if squad != null:
		var spawn := WaveSpawn.new()
		spawn.squad = squad
		spawn.times = 5
		spawn.interval = 0.2
		wave.spawns.append(spawn)
	return wave


func _new_spawner(world: Node2D) -> WaveSpawner:
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 8
	spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(spawner)
	return spawner


## World with a target at the center and a spawner already running the boss.
func _start_boss(boss_data: BossData, squad: SquadData = null) -> WaveSpawner:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.start_wave(_boss_wave(boss_data, squad), target)
	return spawner


func _body_health_sum(boss: MotherLeech) -> int:
	var total: int = 0
	for body: LeechBody in boss.get_active_bodies():
		total += body.health
	return total


func _test_data() -> void:
	var leech: BossData = MOTHER_LEECH
	_check(leech.get_phase_count() == 3, "bosses have 3 phases (thresholds at 66 % and 33 %)")
	_check(leech.get_phase_for(100, 100) == 0 and leech.get_phase_for(66, 100) == 1 and leech.get_phase_for(33, 100) == 2,
			"phase changes exactly at 66 % and 33 %")
	_check(leech.get_tempo(2) > leech.get_tempo(1) and leech.get_tempo(1) > leech.get_tempo(0), "each phase is faster")
	var fortress: FortressData = FORTRESS
	_check(fortress.scene != null and leech.scene != null, "both bosses have a scene")
	var wave: WaveData = load("res://data/waves/floor_07.tres")
	_check(wave.has_boss() and wave.boss == MOTHER_LEECH, "floor 7 (end of stage 1) is the mother leech")
	wave = load("res://data/waves/floor_14.tres")
	_check(wave.has_boss() and wave.boss == FORTRESS, "floor 14 (end of stage 2) is the fortress")


func _test_rare_items() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rare: Array[ItemData] = ITEM_POOL.pick_random(10, rng, [], ItemData.Rarity.KEY)
	var only_rare: bool = not rare.is_empty()
	for item: ItemData in rare:
		only_rare = only_rare and item.rarity == ItemData.Rarity.KEY
	_check(only_rare, "boss reward can ask for rare items only (%d found)" % rare.size())


func _test_mother_leech_splits() -> void:
	var spawned: Array[Boss] = []
	var phases: Array[int] = []
	var spawner: WaveSpawner = _start_boss(_quick(MOTHER_LEECH))
	spawner.boss_spawned.connect(func(b: Boss) -> void: spawned.append(b))
	await _frames(2)
	var boss: MotherLeech = spawner.current_boss as MotherLeech
	_check(boss != null, "the floor brings the mother leech")
	if boss == null:
		return
	boss.phase_changed.connect(func(p: int) -> void: phases.append(p))
	_check(spawner.alive_count == 1, "the boss counts as one enemy")
	_check(boss.get_active_bodies().is_empty() and not boss.is_fighting, "during the intro it cannot be hit")
	await _seconds(0.2)
	var bodies: Array[LeechBody] = boss.get_active_bodies()
	_check(bodies.size() == 1 and bodies[0].health == boss.max_health, "after the intro there is one body with all the health")
	var big_radius: float = bodies[0].radius
	bodies[0].take_damage(roundi(boss.max_health * 0.4))
	await _frames(2)
	bodies = boss.get_active_bodies()
	_check(boss.phase == 1 and bodies.size() == 2, "at 66 %% it splits in two (bodies %d)" % bodies.size())
	_check(_body_health_sum(boss) == boss.health, "the halves share the remaining health (%d = %d)" % [_body_health_sum(boss), boss.health])
	_check(bodies.size() == 2 and bodies[0].radius < big_radius, "the halves are smaller")
	for body: LeechBody in bodies:
		body.take_damage(roundi(boss.max_health / 6.0))
	await _frames(2)
	bodies = boss.get_active_bodies()
	_check(boss.phase == 2 and bodies.size() == 4, "at 33 %% every body splits again (bodies %d)" % bodies.size())
	_check(_body_health_sum(boss) == boss.health, "four bodies still add up to the boss health")
	_check(phases == [1, 2], "phase_changed fires once per phase")
	var inside: bool = true
	for body: LeechBody in bodies:
		inside = inside and ARENA_BOUNDS.has_point(body.global_position)
	_check(inside, "split bodies stay inside the arena")


## The minimap follows the bodies, not the point where the boss appeared.
func _test_mother_leech_on_minimap() -> void:
	var spawner: WaveSpawner = _start_boss(_quick(MOTHER_LEECH))
	await _frames(2)
	var boss: MotherLeech = spawner.current_boss as MotherLeech
	var start: Vector2 = boss.global_position
	_check(boss.get_map_positions() == PackedVector2Array([start]), "minimap: during the intro it shows where the leech appears")
	await _seconds(1.5)
	var points: PackedVector2Array = boss.get_map_positions()
	_check(points.size() == 1 and points[0].distance_to(start) > 40.0, "minimap: the icon moves with the leech before it splits")
	boss.get_active_bodies()[0].take_damage(roundi(boss.max_health * 0.4))
	await _seconds(0.5)
	points = boss.get_map_positions()
	var bodies: Array[LeechBody] = boss.get_active_bodies()
	_check(points.size() == 2 and points[0] == bodies[0].global_position and points[1] == bodies[1].global_position,
			"minimap: one icon on each half after the split")


func _test_mother_leech_attacks() -> void:
	var stats: MotherLeechData = _quick(MOTHER_LEECH)
	stats.lunge_interval = 0.6
	stats.brood_interval = 0.6
	var spawner: WaveSpawner = _start_boss(stats)
	await _seconds(0.3)
	var boss: MotherLeech = spawner.current_boss as MotherLeech
	var body: LeechBody = boss.get_active_bodies()[0]
	var saw_windup: bool = false
	var warned: bool = false
	var lunged_after_warning: bool = false
	for i: int in 240:
		await physics_frame
		if body.state == LeechBody.State.WINDUP:
			saw_windup = true
			warned = warned or boss.get_telegraph().get_warning_count() > 0
		elif body.state == LeechBody.State.LUNGE and saw_windup:
			lunged_after_warning = true
			break
	_check(saw_windup and warned, "a charge glows along its lane before it starts")
	_check(lunged_after_warning, "the charge comes right after the warning")
	await _seconds(1.5)
	_check(spawner.alive_count > 1, "it spits out small leeches that count for the floor (alive %d)" % spawner.alive_count)


func _test_fortress_shield_and_phases() -> void:
	var stats: FortressData = _quick(FORTRESS)
	var spawner: WaveSpawner = _start_boss(stats)
	await _seconds(0.3)
	var boss: Fortress = spawner.current_boss as Fortress
	_check(boss != null and boss.max_health == stats.core_health + stats.turret_health * stats.turret_count,
			"fortress health is its core plus its turrets")
	if boss == null:
		return
	_check(boss.get_alive_turrets().size() == stats.turret_count, "all %d turrets are up" % stats.turret_count)
	var start_position: Vector2 = boss.global_position
	boss.get_core().take_damage(9990)
	_check(boss.health == boss.max_health and boss.get_core().is_active, "the shielded core takes no damage")
	var turrets: Array[FortressTurret] = boss.get_alive_turrets()
	for i: int in 2:
		turrets[i].take_damage(9990)
	await _frames(2)
	_check(boss.phase == 1, "two turrets down reaches phase 2")
	_check(not boss.is_core_exposed(), "the core stays shielded while a turret lives")
	for i: int in range(2, turrets.size()):
		turrets[i].take_damage(9990)
	await _frames(2)
	_check(boss.get_alive_turrets().is_empty() and boss.is_core_exposed(), "with every turret gone the core is exposed")
	_check(boss.health == stats.core_health, "only the core health is left (%d)" % boss.health)
	_check(boss.phase == 2, "the exposed core is phase 3")
	_check(boss.global_position == start_position, "the fortress never moves")
	await _seconds(4.0)
	_check(spawner.get_projectile_count() > 0, "the lone core keeps shooting (%d bullets)" % spawner.get_projectile_count())


## Marca de cazador (+50 % health): breaking every part must still defeat it.
func _test_fortress_scaled_health_can_die() -> void:
	var stats: FortressData = _quick(FORTRESS)
	var spawner: WaveSpawner = _start_boss(stats)
	var boss: Fortress = spawner.current_boss as Fortress
	var base: int = boss.max_health
	boss.scale_max_health(1.5)
	await _seconds(0.3)
	_check(absi(boss.max_health - roundi(base * 1.5)) <= stats.turret_count + 1 and boss.health == boss.max_health,
			"scaled fortress has +50 %% health (%d of %d)" % [boss.max_health, base])
	for turret: FortressTurret in boss.get_alive_turrets():
		turret.take_damage(turret.health)
	await _frames(2)
	_check(boss.is_core_exposed() and boss.health == boss.get_core().health, "only the scaled core is left")
	boss.get_core().take_damage(boss.get_core().health)
	_check(boss.is_defeated, "breaking every part of a scaled fortress defeats it")


func _test_fortress_attacks_are_telegraphed() -> void:
	var spawner: WaveSpawner = _start_boss(_quick(FORTRESS))
	await _seconds(0.25)
	var boss: Fortress = spawner.current_boss as Fortress
	var warned_before_fire: bool = false
	var max_warnings: int = 0
	var saw_spiral: bool = false
	var spiral_bullets: int = 0
	for i: int in 60 * 12:
		await physics_frame
		max_warnings = maxi(max_warnings, boss.get_telegraph().get_warning_count())
		if spawner.get_projectile_count() > 0 and not warned_before_fire:
			warned_before_fire = max_warnings > 0
			if not warned_before_fire:
				break
		if boss.attack == Fortress.Attack.SPIRAL:
			saw_spiral = true
			spiral_bullets = maxi(spiral_bullets, spawner.get_projectile_count())
	_check(warned_before_fire, "every turret shows its cone before the first fan")
	_check(max_warnings >= 4, "one cone per turret (%d)" % max_warnings)
	_check(saw_spiral and spiral_bullets > 20, "then it spins and fires a spiral (%d bullets)" % spiral_bullets)


func _test_boss_ends_floor() -> void:
	var defeated: Array[int] = [0]
	var cleared: Array[int] = [0]
	var spawner: WaveSpawner = _start_boss(_quick(FORTRESS), CHASER_TRIO)
	spawner.boss_defeated.connect(func(_d: BossData, _p: Vector2) -> void: defeated[0] += 1)
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	await _seconds(0.5)
	var boss: Fortress = spawner.current_boss as Fortress
	_check(spawner.alive_count > 1, "squads of the floor appear next to the boss")
	for turret: FortressTurret in boss.get_alive_turrets():
		turret.take_damage(9990)
	await _frames(2)
	_check(cleared[0] == 0, "the floor is not over while the boss lives")
	boss.get_core().take_damage(9990)
	await _frames(2)
	_check(defeated[0] == 1 and cleared[0] == 1, "defeating the boss clears the floor once")
	_check(spawner.alive_count == 0 and spawner.get_projectile_count() == 0, "its minions and bullets go with it")
	_check(spawner.current_boss == null, "the spawner lets go of the boss")
	await _seconds(Boss.DEATH_TIME + 0.2)
	_check(not is_instance_valid(boss), "the boss frees itself after its death burst")
	await _seconds(2.5)
	_check(spawner.alive_count == 0 and cleared[0] == 1, "no squad comes after the boss falls")


func _test_stop_wave_removes_boss() -> void:
	var spawner: WaveSpawner = _start_boss(_quick(MOTHER_LEECH))
	await _seconds(0.3)
	var boss: Boss = spawner.current_boss
	spawner.stop_wave()
	await _frames(2)
	_check(not is_instance_valid(boss) and spawner.current_boss == null, "stop_wave removes the boss")


## A boss that comes later than every squad: killing the squads first must
## not end the floor before the boss shows up.
func _test_late_boss_keeps_floor_open() -> void:
	var world: Node2D = _new_world()
	var target := Node2D.new()
	world.add_child(target)
	var spawner: WaveSpawner = _new_spawner(world)
	var cleared: Array[int] = [0]
	spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	var wave: WaveData = _boss_wave(_quick(MOTHER_LEECH), CHASER_TRIO)
	wave.spawns[0].times = 1
	wave.boss_start_time = 0.5
	spawner.start_wave(wave, target)
	await _frames(2)
	for child: Node in spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			enemy.take_damage(9999)
	await _frames(2)
	_check(cleared[0] == 0 and spawner.is_running, "killing every squad before the boss comes does not end the floor")
	await _seconds(0.7)
	_check(spawner.current_boss != null and cleared[0] == 0, "the late boss appears and the floor goes on")
	spawner.stop_wave()


func _test_boss_bar() -> void:
	var world: Node2D = _new_world()
	var bar: BossBar = BOSS_BAR_SCENE.instantiate()
	var layer := CanvasLayer.new()
	world.add_child(layer)
	layer.add_child(bar)
	var target := Node2D.new()
	world.add_child(target)
	var spawner: WaveSpawner = _new_spawner(world)
	spawner.boss_spawned.connect(bar.show_boss)
	spawner.start_wave(_boss_wave(_quick(MOTHER_LEECH)), target)
	await _frames(2)
	_check(bar.visible and is_equal_approx(bar.get_fraction(), 1.0), "the boss bar appears full")
	await _seconds(0.2)
	var boss: MotherLeech = spawner.current_boss as MotherLeech
	boss.get_active_bodies()[0].take_damage(boss.max_health / 2)
	await _frames(2)
	_check(is_equal_approx(bar.get_fraction(), float(boss.health) / float(boss.max_health)), "the bar follows the boss health")
	for body: LeechBody in boss.get_active_bodies():
		body.take_damage(9999)
	await _seconds(BossBar.HIDE_DELAY + 0.3)
	_check(not bar.visible, "the bar hides after the boss is defeated")
	# The next boss (a later floor) must show the bar again, fully opaque.
	spawner.start_wave(_boss_wave(_quick(FORTRESS)), target)
	await _frames(2)
	_check(bar.visible and is_equal_approx(bar.modulate.a, 1.0), "the bar shows again, opaque, for the next boss")
