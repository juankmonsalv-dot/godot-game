extends SceneTree
## Automatic checks for the eight theme bosses of issue 308 (StagedBoss).
## Run: godot --headless --path game --fixed-fps 60 -s res://tests/bosses/theme_bosses_test.gd [-- --boss=orbital]
## Exits with code 1 if any check fails.

const ARENA_BOUNDS: Rect2 = Rect2(-1150.0, -1150.0, 2300.0, 2300.0)
const THEMES: Dictionary = {
	&"dredger": &"derelict", &"borer": &"miners", &"ringmaster": &"carnival", &"medusa": &"nebula",
	&"midnight": &"clockmakers", &"orbital": &"machines", &"king": &"eclipse", &"source": &"signal",
}

## Stands in for the ship: takes hits without dying.
class Dummy:
	extends CharacterBody2D
	var damage_taken: int = 0

	func _init() -> void:
		collision_layer = EnemyProjectile.PLAYER_MASK
		collision_mask = 0
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		var shape := CollisionShape2D.new()
		shape.shape = CircleShape2D.new()
		(shape.shape as CircleShape2D).radius = 14.0
		add_child(shape)

	func take_damage(amount: int) -> void:
		damage_taken += amount

var _failures: int = 0
var _target: Dummy
var _spawner: WaveSpawner


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: StringName = &""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--boss="):
			only = StringName(arg.trim_prefix("--boss="))
	for id: StringName in THEMES:
		if only == &"" or only == id:
			await _test_full_fight(id)
			await call(&"_test_" + id)
	print("Theme bosses: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _fight(id: StringName, attack_pause: float = -1.0) -> Boss:
	for child: Node in root.get_children():
		if child is Node2D:
			child.free()
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	_target = Dummy.new()
	world.add_child(_target)
	_spawner = WaveSpawner.new()
	_spawner.prewarm_count = 8
	_spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(_spawner)
	var data: StagedBossData = (load("res://data/bosses/%s.tres" % id) as BossData).duplicate() as StagedBossData
	data.intro_time = 0.05
	if attack_pause >= 0.0:
		data.attack_pause = attack_pause
	var wave := WaveData.new()
	wave.boss = data
	_spawner.start_wave(wave, _target)
	await _until(func() -> bool: return _spawner.current_boss.is_fighting, 2.0)
	return _spawner.current_boss


func _hurt_to(boss: Boss, fraction: float) -> void:
	boss.apply_damage(boss.health - floori(float(boss.max_health) * fraction))
	await _frames(2)


## Every phase, against a ship that never moves: it must get hurt, and the floor must end.
func _test_full_fight(id: StringName) -> void:
	var boss: Boss = await _fight(id)
	var cleared: Array[int] = [0]
	_spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] += 1)
	_check(boss.data.theme == THEMES[id], "%s: belongs to its theme" % id)
	_check(BossSprites.has_sprite(id), "%s: has its sprite" % id)
	var most_bullets: int = 0
	var inside: bool = true
	var hurt: PackedInt32Array = []
	for fraction: float in [0.6, 0.3, 0.0]:
		var before: int = _target.damage_taken
		for i: int in 960:
			await physics_frame
			most_bullets = maxi(most_bullets, _spawner.get_projectile_count())
			inside = inside and ARENA_BOUNDS.has_point(boss.global_position)
		hurt.append(_target.damage_taken - before)
		if fraction > 0.0:
			await _hurt_to(boss, fraction)
	_check(boss.phase == 2, "%s: reaches phase 3" % id)
	_check(hurt[0] + hurt[1] + hurt[2] >= 3, "%s: hurts a ship that stays still (16 s per phase: %s)" % [id, hurt])
	_check(most_bullets <= boss.data.projectile_reserve, "%s: its bullets fit in the reserve (%d of %d)" % [id, most_bullets, boss.data.projectile_reserve])
	_check(inside, "%s: stays in the arena" % id)
	boss.apply_damage(boss.health)
	await _frames(3)
	_check(cleared[0] == 1 and _spawner.current_boss == null, "%s: beating it clears the floor" % id)
	await _frames(100)


func _test_dredger() -> void:
	var boss: Dredger = await _fight(&"dredger", 0.1) as Dredger
	_check(await _until(boss.is_sucking, 4.0), "dredger: opens the hatch")
	var before: float = _target.global_position.distance_to(boss.global_position)
	var health: int = boss.health
	boss.body.take_damage(10.0)
	_check(health - boss.health == 20, "dredger: an open hatch takes double damage")
	var scrap: BossPart = boss.get_scraps()[0]
	scrap.take_damage(5000.0)
	_check(not scrap.is_active, "dredger: scrap can be shot down")
	await _frames(60)
	_check(_target.global_position.distance_to(boss.global_position) < before - 60.0, "dredger: drags the ship in")
	_check(await _until(func() -> bool: return boss.shield > 0, 6.0), "dredger: scrap that arrives is shield")
	health = boss.health
	boss.body.take_damage(2.0)
	_check(boss.health == health, "dredger: the shield takes the hit")


func _test_borer() -> void:
	var boss: Borer = await _fight(&"borer", 0.1) as Borer
	var field := AsteroidField.new()
	current_scene.add_child(field)
	_check(await _until(func() -> bool: return boss.charging, 8.0), "borer: marks a tunnel")
	var rng := RandomNumberGenerator.new()
	field.add_rock(boss.global_position.lerp(boss.tunnels[0].to, 0.5), 45.0, rng, 5)
	var start: Vector2 = boss.global_position
	_check(await _until(boss.is_drilling, 3.0) and boss.global_position.distance_to(start) < 40.0, "borer: waits for the warning to end")
	await _until(func() -> bool: return not boss.is_drilling(), 4.0)
	_check(field.get_count() == 0 and boss.global_position.distance_to(start) > 200.0, "borer: charges through rocks")
	await _hurt_to(boss, 0.6)
	_check(await _until(func() -> bool: return not boss.get_dynamite().is_empty(), 12.0), "borer: plants dynamite in phase 2")
	var stick: BossPart = boss.get_dynamite()[0]
	_target.global_position = Vector2(1000.0, 1000.0)
	stick.global_position = boss.global_position + Vector2(90.0, 0.0)
	var health: int = boss.health
	stick.take_damage(100.0)
	_check(not stick.is_active and boss.health < health, "borer: dynamite shot beside it hurts it")


func _test_ringmaster() -> void:
	var boss: Ringmaster = await _fight(&"ringmaster", 0.1) as Ringmaster
	_check(await _until(func() -> bool: return not boss.balls.is_empty(), 3.0), "ringmaster: juggles")
	_check(boss.balls[0].left > 0.8, "ringmaster: the path shows before the ball leaves")
	var path := PackedVector2Array([Vector2.ZERO, Vector2(100.0, 0.0), Vector2(100.0, 50.0)])
	_check(Ringmaster.place_on(path, 120.0) == Vector2(100.0, 20.0), "ringmaster: balls turn at the corners")
	await _hurt_to(boss, 0.6)
	_check(await _until(func() -> bool: return boss.get_balloons().size() >= 4, 10.0), "ringmaster: balloons in phase 2")
	var bombs: Array[BossPart] = boss.get_balloons().filter(boss.is_bomb)
	_check(bombs.size() == boss.ringmaster_data().bombs, "ringmaster: some are bombs")
	var blasts: int = boss.get_hazards().get_blast_count()
	bombs[0].take_damage(1.0)
	_check(boss.get_hazards().get_blast_count() == blasts + 1, "ringmaster: a bomb warns and blows up")
	await _hurt_to(boss, 0.3)
	_check(await _until(func() -> bool: return not boss.spotlights.is_empty(), 12.0), "ringmaster: spotlights in phase 3")
	_check(boss.ringmaster_data().spotlight_speed < 260.0, "ringmaster: the ship outruns the lights")


func _test_medusa() -> void:
	var boss: Medusa = await _fight(&"medusa", 0.1) as Medusa
	boss.reveal_left = 0.0
	var health: int = boss.health
	boss.body.take_damage(100.0)
	_check(health - boss.health == 35, "medusa: the fog takes most of the hit (%d)" % (health - boss.health))
	_check(await _until(func() -> bool: return not boss.pulses.is_empty(), 6.0) and not boss.is_hidden(), "medusa: her pulse shows her")
	health = boss.health
	boss.body.take_damage(100.0)
	_check(health - boss.health == 100, "medusa: in sight she takes it all")
	var pulse: Dictionary = boss.pulses[0]
	_target.global_position = boss.global_position + Vector2.from_angle(pulse.gap) * (float(pulse.radius) + 60.0)
	var hurt: int = _target.damage_taken
	await _frames(40)
	_check(_target.damage_taken == hurt, "medusa: the gap of a ring is safe")
	boss.pulses.clear()
	boss._add_pulse(0.0)
	_target.global_position = boss.global_position + Vector2.LEFT * 180.0
	await _frames(45)
	_check(_target.damage_taken == hurt + Balance.HULL_UNIT, "medusa: the ring hurts once")


func _test_midnight() -> void:
	var boss: Midnight = await _fight(&"midnight", 0.0) as Midnight
	_check(boss.dial_radius > 900.0 and boss.midnight_data().dial_close_speed < 260.0, "midnight: the dial starts wide and closes slower than the ship")
	await _frames(30)
	_check(_spawner.get_projectile_count() >= boss.midnight_data().needles, "midnight: needles wait frozen")
	_check(boss.hour == 0, "midnight: nothing leaves before the stroke")
	_check(await _until(func() -> bool: return boss.hour == 1, 4.0), "midnight: the first hour strikes")
	_check(await _until(func() -> bool: return not is_nan(boss.sweep_from), 14.0) and boss.hour == 4, "midnight: the hand comes from the fifth hour")
	_check(boss.dial_radius == 460.0, "midnight: the dial has closed")
	boss.sweep_from = NAN
	_target.global_position = boss.global_position + Vector2(300.0, 0.0)
	_check(not boss.is_outside(_target.global_position), "midnight: near it the ground is safe")
	_target.collision_layer = 0
	_target.global_position = boss.global_position + Vector2(700.0, 0.0)
	var hurt: int = _target.damage_taken
	await _frames(30)
	_check(_target.damage_taken == hurt, "midnight: leaving the dial gives a moment to come back")
	await _frames(100)
	_check(_target.damage_taken == hurt + 2 * Balance.HULL_UNIT, "midnight: staying out hurts again and again (%d)" % (_target.damage_taken - hurt))
	_target.collision_layer = EnemyProjectile.PLAYER_MASK
	var from: float = 0.0
	_target.global_position = boss.global_position + Vector2.from_angle(from - 0.4) * 200.0
	_check(not boss.is_in_sweep(_target.global_position, from) and boss.is_in_sweep(boss.global_position + Vector2.from_angle(from + 0.3) * 200.0, from),
			"midnight: only the red part is swept")
	_check(await _until(boss.is_resting, 40.0), "midnight: rests after the twelfth")
	var health: int = boss.health
	boss.body.take_damage(10.0)
	_check(health - boss.health == 20, "midnight: resting it takes double damage")


func _test_orbital() -> void:
	var boss: Orbital = await _fight(&"orbital") as Orbital
	_check(boss.get_segments().size() == 9 and boss.chains.size() == 1, "orbital: one chain of nine gears")
	var health: int = boss.health
	boss.body.take_damage(50.0)
	_check(boss.health == health, "orbital: the head is armored")
	await _frames(120)
	var worst: float = 0.0
	var chain: Orbital.Chain = boss.chains[0]
	for i: int in chain.parts.size() - 1:
		worst = maxf(worst, chain.parts[i].global_position.distance_to(chain.parts[i + 1].global_position))
	_check(worst < 75.0, "orbital: the chain holds together (%d px)" % roundi(worst))
	var middle: BossPart = chain.parts[5]
	middle.take_damage(5000.0)
	_check(boss.chains.size() == 2 and not middle.is_active, "orbital: breaking a gear cuts it in two")
	_check(health - boss.health == 1900, "orbital: a gear counts its health and no more")
	await _frames(60)
	for part: BossPart in boss.get_segments().slice(0, 2):
		part.take_damage(5000.0)
	await _frames(2)
	health = boss.health
	boss.body.take_damage(50.0)
	_check(boss.health == health - 50, "orbital: with three broken the head opens")
	for part: BossPart in boss.get_segments():
		part.take_damage(5000.0)
	await _frames(120)
	_check(boss.chains.size() == 1 and boss.is_fighting, "orbital: the head fights on alone")


func _test_king() -> void:
	var boss: EclipseKing = await _fight(&"king", 0.1) as EclipseKing
	var health: int = boss.health
	boss.body.take_damage(100.0)
	_check(health - boss.health == 30, "king: the shield takes most of the hit")
	for i: int in 3:
		_check(not boss.is_open(), "king: %d lanterns are not enough" % i)
		boss.lanterns[i].take_damage(1.0)
	_check(boss.is_open(), "king: three lanterns open him")
	health = boss.health
	boss.body.take_damage(100.0)
	_check(health - boss.health == 100, "king: open he takes it all")
	_check(await _until(func() -> bool: return not boss.is_open(), 12.0) and not boss.is_lit(boss.lanterns[0]), "king: he blows them out again")
	await _hurt_to(boss, 0.6)
	_check(await _until(func() -> bool: return boss.shade != Vector2.INF, 12.0), "king: the flash shows its shade first")
	_check(boss.shade.distance_to(_target.global_position) < 260.0 * 1.4, "king: the shade is within reach")
	for bullet: Node in boss.get_bullets():
		(bullet as EnemyProjectile).expire()
	_target.global_position = boss.shade
	var hurt: int = _target.damage_taken
	await _until(func() -> bool: return boss.flash_shown > 0.0, 4.0)
	_check(_target.damage_taken == hurt, "king: the shade is safe")


func _test_source() -> void:
	var boss: UnknownSource = await _fight(&"source") as UnknownSource
	_check(boss.get_antennas().size() == 2, "source: two antennas")
	boss.apply_damage(200)
	var health: int = boss.health
	await _frames(120)
	_check(boss.health > health, "source: they heal it")
	for antenna: BossPart in boss.get_antennas():
		antenna.take_damage(5000.0)
	await _frames(2)
	health = boss.health
	await _frames(60)
	_check(boss.health == health, "source: without them it does not heal")
	await _hurt_to(boss, 0.6)
	boss._heal = 5000.0
	boss._raise_antennas()
	await _frames(5)
	_check(boss.phase == 1 and boss.health <= floori(float(boss.max_health) * 0.66), "source: healing never undoes a phase")
	boss.interrupt()
	boss._replay(UnknownSource.Replay.HAMMER)
	var weaker: Callable = func(blast: Dictionary) -> bool: return is_equal_approx(blast.radius, boss.source_data().hammer_radius * 0.7)
	var again: bool = await _until(func() -> bool: return boss.get_hazards()._blasts.any(weaker), 1.5)
	_check(again, "source: the hammer lands twice, weaker")
