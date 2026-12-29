extends SceneTree
## Enemies of issue 211 (Pirates, Creatures, Derelicts and Order): each has data, theme, squad,
## sprite, codex design and sounds; and their mechanics work in a real WaveSpawner.
## Run: godot --headless --path game -s res://tests/gameplay/stage_one_enemies_test.gd

const NEW_ENEMIES: Dictionary = {
	&"boarder": &"pirates", &"broadsider": &"pirates", &"powder_keg": &"pirates",
	&"spore_larva": &"creatures", &"urchin": &"creatures",
	&"salvager": &"derelict", &"assembler": &"derelict", &"cargo_pod": &"derelict", &"alarm_buoy": &"derelict",
	&"patroller": &"order", &"inquisitor": &"order", &"custodian": &"order",
}
const SKILL_SOUNDS: Array[StringName] = [
	&"boarder", &"broadsider", &"powder_keg", &"spore_larva", &"urchin", &"salvager", &"assembler",
	&"alarm_buoy", &"inquisitor", &"custodian",
]
const SHIP_SOURCE: String = """extends CharacterBody2D
var damage_taken: int = 0
var slow: float = 1.0
func take_damage(amount: int) -> void:
	damage_taken += amount
func apply_slow(factor: float, _seconds: float) -> void:
	slow = factor
"""
const STEP: float = 1.0 / 60.0

var _failed: bool = false
var _ship: CharacterBody2D
var _spawner: WaveSpawner


func _initialize() -> void:
	for id: StringName in NEW_ENEMIES:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		_check(data != null and data.id == id, "%s: data" % id)
		if data == null:
			continue
		_check(data.theme == NEW_ENEMIES[id], "%s: theme" % id)
		_check(_theme_has(NEW_ENEMIES[id], id), "%s: no squad in its theme" % id)
		_check(EnemySprites.has_sprite(id), "%s: no sprite" % id)
		_check(ShipDesigns.has_design(id) and ShipDesigns.ENEMY_IDS.has(id), "%s: no codex design" % id)
		_check(ResourceLoader.exists("res://assets/audio/sfx/enemy_death_%s.wav" % id), "%s: no death sound" % id)
	for id: StringName in SKILL_SOUNDS:
		_check(ResourceLoader.exists("res://assets/audio/sfx/enemy_skill_%s.wav" % id), "%s: no skill sound" % id)
	await process_frame
	var script := GDScript.new()
	script.source_code = SHIP_SOURCE
	script.reload()
	_ship = CharacterBody2D.new()
	_ship.set_script(script)
	_ship.collision_layer = 1
	_ship.collision_mask = 16
	var collision := CollisionShape2D.new()
	collision.shape = CircleShape2D.new()
	(collision.shape as CircleShape2D).radius = 12.0
	_ship.add_child(collision)
	root.add_child(_ship)
	_spawner = WaveSpawner.new()
	_spawner.spawn_bounds = Rect2(-800, -500, 1600, 1000)
	root.add_child(_spawner)
	for test: Callable in [_hook, _broadside, _blast, _cloud, _bounce, _revive, _scrap, _cover, _alarm, _patrol, _inquisitor, _wall]:
		_new_wave()
		await test.call()
	_spawner.stop_wave()
	_check(EnemyTactics.blockers.is_empty() and EnemyTactics.absorbers.is_empty() and EnemyTactics._patrols.is_empty(),
			"registries keep enemies that left")
	print("stage_one_enemies_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _new_wave() -> void:
	_spawner.start_wave(WaveData.new(), _ship, WaveSpawner.TimelineMode.NONE)
	_spawner.hold_clear = true
	_spawner.set_process(false)
	_spawner.is_running = true
	_ship.global_position = Vector2.ZERO
	_ship.set(&"damage_taken", 0)
	_ship.set(&"slow", 1.0)


func _hook() -> void:
	var boarder: Enemy = _spawn(&"boarder", Vector2(300, 0))
	boarder._tactics._timer = 0.0
	var dragged: bool = await _until(func() -> bool: return boarder._tactics.hook_state == EnemyTactics.HookState.DRAG, 90)
	_check(dragged, "boarder: hook never caught the ship")
	await _frames(20)
	_check(_ship.global_position.x > 40.0, "boarder: ship not dragged (%.0f)" % _ship.global_position.x)
	boarder.take_damage(1.0)
	_check(boarder._tactics.hook_state == EnemyTactics.HookState.IDLE, "boarder: a hit does not cut the cable")
	var before: Vector2 = _ship.global_position
	await _frames(5)
	_check(_ship.global_position.is_equal_approx(before), "boarder: keeps dragging after the cut")


func _broadside() -> void:
	var ship: Enemy = _spawn(&"broadsider", Vector2(0, -250))
	ship._heading = Vector2.DOWN
	ship._fire_cooldown = 0.0
	ship._tactics._update_broadside(STEP, Vector2.DOWN)
	_check(_spawner.get_projectile_count() == 0, "broadsider: fires ahead")
	ship._heading = Vector2.RIGHT
	ship.rotation = 0.0
	ship._fire_cooldown = 0.0
	ship._tactics._update_broadside(STEP, Vector2.DOWN)
	_check(_spawner.get_projectile_count() == ship.data.burst_count * 2, "broadsider: %d bullets" % _spawner.get_projectile_count())
	for i: int in 900:
		ship._tactics.sail(STEP)
	var distance: float = ship.global_position.length()
	_check(distance > 120.0 and distance < 480.0, "broadsider: ends at %.0f px" % distance)


func _blast() -> void:
	var keg: Enemy = _spawn(&"powder_keg", Vector2(400, 0))
	var second: Enemy = _spawn(&"powder_keg", Vector2(480, 0))
	var near: Enemy = _spawn(&"chaser", Vector2(540, 30))
	var far: Enemy = _spawn(&"chaser", Vector2(-600, 0))
	keg.take_damage(9999.0)
	await _frames(4)
	_check(not second.is_active and not near.is_active, "powder keg: no chain")
	_check(far.is_active, "powder keg: hurts far enemies")
	_check(int(_ship.get(&"damage_taken")) == 0, "powder keg: hurts the ship from afar")
	var close: Enemy = _spawn(&"powder_keg", Vector2(80, 0))
	close.take_damage(9999.0)
	_check(int(_ship.get(&"damage_taken")) >= close.data.blast_damage, "powder keg: ship unhurt inside the blast")


func _cloud() -> void:
	var larva: Enemy = _spawn(&"spore_larva", Vector2(50, 0))
	larva.take_damage(9999.0)
	await _frames(4)
	_check(_zones().size() == 1 and float(_ship.get(&"slow")) < 1.0, "spore larva: no cloud or no slow")
	_spawner.finish_wave()
	await _frames(2)
	_check(_zones().is_empty(), "spore larva: the cloud outlives the wave")


func _bounce() -> void:
	var urchin: Enemy = _spawn(&"urchin", Vector2(600, 300))
	urchin._heading = Vector2(1, 0.4).normalized()
	for i: int in 1800:
		urchin._tactics.bounce(STEP)
		if not _spawner.spawn_bounds.grow(1.0).has_point(urchin.global_position):
			_check(false, "urchin: left the arena")
			return
	_check(urchin._tactics._bounces >= 4, "urchin: %d bounces" % urchin._tactics._bounces)


func _revive() -> void:
	var fallen: Enemy = _spawn(&"turret", Vector2(300, 200))
	fallen.take_damage(9999.0)
	var salvager: Enemy = _spawn(&"salvager", Vector2(300, 120))
	var back: bool = await _until(func() -> bool: return _spawner.get_active_enemies().size() == 2, 240)
	_check(back, "salvager: nothing came back")
	if not back:
		return
	for enemy: Enemy in _spawner.get_active_enemies():
		if enemy == salvager:
			continue
		_check(enemy.data.id == &"turret" and enemy.health < enemy.max_health, "salvager: wrong health")
		enemy.take_damage(9999.0)
	_check(EnemyTactics.wrecks.is_empty(), "salvager: the same enemy can come back twice")


func _scrap() -> void:
	var assembler: Enemy = _spawn(&"assembler", Vector2(300, 0))
	var first: int = assembler.max_health
	for i: int in 6:
		_spawn(&"chaser", Vector2(350, 40)).take_damage(9999.0)
	_check(assembler._tactics.scrap_level == 4 and assembler.max_health > first, "assembler: level %d" % assembler._tactics.scrap_level)
	assembler._weapons.fire()
	_check(_spawner.get_projectile_count() == 5, "assembler: %d bullets" % _spawner.get_projectile_count())


func _cover() -> void:
	var pod: Enemy = _spawn(&"cargo_pod", Vector2(150, 0))
	_check(EnemyTactics.blocks(Vector2(300, 0), Vector2(100, 0)), "cargo pod: does not block")
	_check(not EnemyTactics.blocks(Vector2(300, 100), Vector2(100, 100)), "cargo pod: blocks far bullets")
	pod.set_physics_process(false)
	_spawner.get_projectile_pool().fire(Vector2(260, 0), Vector2.LEFT, 600.0, 1, 3.0, Color.RED)
	await _frames(40)
	_check(int(_ship.get(&"damage_taken")) == 0, "cargo pod: the bullet went through")
	pod._on_contact(_ship)
	_check(pod.is_active and int(_ship.get(&"damage_taken")) == 0, "cargo pod: contact hurts")


func _alarm() -> void:
	var buoy: Enemy = _spawn(&"alarm_buoy", Vector2(250, 0))
	var turret: Enemy = _spawn(&"turret", Vector2(0, 400))
	turret._fire_cooldown = 90.0
	buoy._age = 0.0
	await _frames(5)
	_check(_spawner.get_projectile_count() == 0, "alarm buoy: alarm without seeing the ship")
	buoy._age = 180.0 / buoy.data.search_spin_degrees
	await _until(func() -> bool: return _spawner.get_projectile_count() > 0, 60)
	_check(_spawner.get_projectile_count() > 0, "alarm buoy: nobody shot")


func _patrol() -> void:
	var trio: Array[Enemy] = []
	for i: int in 3:
		trio.append(_spawn(&"patroller", Vector2(350, 60 * i)))
	await _frames(60)
	var leaders: Array[Enemy] = trio.filter(func(e: Enemy) -> bool: return e._tactics.wingmen.size() == 2)
	_check(leaders.size() == 1, "patroller: no leader with two wingmen")
	if leaders.is_empty():
		return
	_spawner.get_projectile_pool().clear()
	leaders[0]._weapons.fire()
	_check(_spawner.get_projectile_count() == 3, "patroller: volley of %d" % _spawner.get_projectile_count())
	leaders[0].take_damage(9999.0)
	for e: Enemy in trio:
		_check(e == leaders[0] or (e._tactics.is_scattered and e._tactics.leader == null), "patroller: not scattered")


func _inquisitor() -> void:
	var judge: Enemy = _spawn(&"inquisitor", Vector2(400, 0))
	judge._tactics._place_zone()
	await _frames(20)
	_check(_zones().size() == 1 and int(_ship.get(&"damage_taken")) == 0, "inquisitor: burns during the warning")
	await _until(func() -> bool: return int(_ship.get(&"damage_taken")) > 0, 120)
	_check(int(_ship.get(&"damage_taken")) > 0, "inquisitor: zone does not burn")
	judge.take_damage(9999.0)
	await _frames(40)
	_check(_zones().is_empty(), "inquisitor: the zone outlives it")


func _wall() -> void:
	var guard: Enemy = _spawn(&"custodian", Vector2(400, 0))
	guard._tactics._place_zone()
	await _frames(90)
	var zones: Array[EnemyZone] = _zones()
	_check(zones.size() == 1 and zones[0].is_working(), "custodian: no wall")
	guard.global_position = Vector2(400, 300)
	var hit: KinematicCollision2D = _ship.move_and_collide(Vector2(400, 0))
	_check(hit != null and _ship.global_position.x < 200.0, "custodian: the ship crosses the wall")
	var look: LightWall = zones[0]._wall
	_check(look != null and look.warned >= 1.0 and look.fade >= 1.0, "custodian: its look is not up")
	zones[0].take_bullet(zones[0].to_global(Vector2(50, 0)), 1.0)
	_check(look._ripple_at(50.0) > 0.5 and look._ripple_at(-200.0) == 0.0, "custodian: no ripple where the bullet hit")
	guard.take_damage(9999.0)
	await _frames(40)
	_check(_zones().is_empty(), "custodian: the wall outlives it")


func _spawn(id: StringName, at: Vector2) -> Enemy:
	return _spawner._spawn_enemy(load("res://data/enemies/%s.tres" % id), at)


func _zones() -> Array[EnemyZone]:
	var zones: Array[EnemyZone] = []
	for child: Node in _spawner.get_children():
		if child is EnemyZone and not child.is_queued_for_deletion():
			zones.append(child)
	return zones


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _until(condition: Callable, max_frames: int) -> bool:
	for i: int in max_frames:
		if condition.call():
			return true
		await physics_frame
	return bool(condition.call())


func _theme_has(theme_id: StringName, enemy_id: StringName) -> bool:
	for squad: Resource in ThemeCatalog.get_theme(theme_id).squads:
		for member: SquadMember in (squad as SquadData).members:
			if member.enemy.id == enemy_id:
				return true
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		printerr("FAIL: ", message)
