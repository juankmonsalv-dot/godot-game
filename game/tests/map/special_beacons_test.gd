extends SceneTree
## Automatic checks for the special route beacons and the harvest orbs, in the real run scene.
## Run: godot --headless --path game -s res://tests/map/special_beacons_test.gd
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"

var _failures: int = 0
var _run_node: Node
var _route: RouteDirector
var _spawner: WaveSpawner
var _player: Player
var _scrap: ScrapField


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_roll()
	await _start_run()
	await _test_drifter()
	await _test_guarded()
	await _test_pulse()
	await _test_aid()
	await _test_corsair()
	_route.stop_beacons()
	await _test_orbs()
	print("Special beacons: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _until(condition: Callable, timeout: float) -> bool:
	var end: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return condition.call()


func _test_roll() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen: Dictionary = {}
	var ok: bool = true
	for i: int in 400:
		var kinds: Array[BeaconKind.Type] = BeaconKind.roll(3, 0.8, true, rng)
		var hostile: int = 0
		for kind: BeaconKind.Type in kinds:
			seen[kind] = true
			if kind in BeaconKind.HOSTILE:
				hostile += 1
			ok = ok and (kind == BeaconKind.Type.NORMAL or kinds.count(kind) == 1)
		ok = ok and kinds.size() == 3 and hostile <= 1
	_check(ok, "roll: no repeats and one hostile beacon at most")
	_check(seen.size() == BeaconKind.Type.size(), "roll: every kind appears")
	var calm: bool = true
	for i: int in 200:
		for kind: BeaconKind.Type in BeaconKind.roll(3, 1.0, false, rng):
			calm = calm and not kind in BeaconKind.HOSTILE
	_check(calm, "roll: nothing hostile when it is not allowed (boss)")
	_check(BeaconKind.roll(3, 0.0, true, rng).count(BeaconKind.Type.NORMAL) == 3, "roll: chance 0 is all normal")


func _start_run() -> void:
	_run_node = (load(RUN_SCENE) as PackedScene).instantiate()
	_route = _run_node.get_node("RouteDirector")
	_route.beacon_delay = 9999.0
	_run_node.get_node("EventDirector").set(&"event_chance", 0.0)
	root.add_child(_run_node)
	current_scene = _run_node
	_spawner = _run_node.get_node("WaveSpawner")
	_player = _run_node.get_node("Player")
	_scrap = _run_node.get_node("ScrapField")
	_player.invulnerability_time = 9999.0
	_player.take_damage(0)
	await _until(func() -> bool: return _spawner.is_running and not _route._pending.is_empty(), 8.0)
	_check(_route.spawner == _spawner and _route.scrap == _scrap, "the run wires the spawner and the scrap")


## Puts the floor's beacons on the arena, the first one of `kind`, and returns it.
func _beacon(kind: BeaconKind.Type) -> RouteBeacon:
	var nodes: Array[MapNode] = (_run_node.get_node("RunMap") as RunMap).get_next_nodes()
	for node: MapNode in nodes:
		node.revealed = false
	_route.capture_time = 0.4
	var forced: Array[BeaconKind.Type] = [kind]
	_route.spawn_beacons_now(nodes, forced)
	return _route.beacons[0]


## Keeps the ship on the beacon until it is decoded.
func _capture(beacon: RouteBeacon) -> bool:
	return await _until(func() -> bool:
		if is_instance_valid(beacon) and not beacon.is_captured:
			_player.global_position = beacon.global_position
		return beacon.is_captured, 5.0)


func _test_drifter() -> void:
	var beacon: RouteBeacon = _beacon(BeaconKind.Type.DRIFTER)
	var start: Vector2 = beacon.global_position
	await create_timer(0.5).timeout
	_check(beacon.global_position.distance_to(start) > 5.0, "drifter: it moves")
	beacon.global_position = _route._beacon_area().end + Vector2(50.0, 50.0)
	await create_timer(0.2).timeout
	_check(_route._beacon_area().grow(1.0).has_point(beacon.global_position), "drifter: it stays in the arena")
	_check(await _capture(beacon) and beacon.node.revealed, "drifter: it can be decoded and reveals its place")


func _test_guarded() -> void:
	var beacon: RouteBeacon = _beacon(BeaconKind.Type.GUARDED)
	_check(beacon.get_guardians().size() == 2 and beacon.is_locked(), "guarded: two guardians")
	_player.global_position = beacon.global_position
	await create_timer(0.6).timeout
	_check(not beacon.is_captured and beacon.progress == 0.0, "guarded: closed while they live")
	var scrap_before: int = _scrap.get_count()
	for enemy: Enemy in beacon.get_guardians().duplicate():
		for hit: int in 40:
			if enemy in beacon.get_guardians():
				enemy.take_damage(9999)
				await process_frame
	_check(not beacon.is_locked(), "guarded: it opens when both fall")
	_scrap.target = null
	_check(await _capture(beacon), "guarded: then it can be decoded")
	_check(_scrap.get_count() >= scrap_before + BeaconEffects.GUARDED_SCRAP, "guarded: it pays scrap")
	_scrap.target = _player


func _test_pulse() -> void:
	var beacon: RouteBeacon = _beacon(BeaconKind.Type.PULSE)
	_spawner.damage_all_enemies(9999, false)
	_spawner.spawn_enemy_at(load("res://data/enemies/turret.tres"), beacon.global_position + Vector2(200.0, 0.0))
	var enemy: Enemy = _spawner.get_active_enemies().back()
	await _capture(beacon)
	_check((enemy.get(&"_knockback") as Vector2).length() > 100.0, "pulse: it shoves enemies away")


func _test_aid() -> void:
	var beacon: RouteBeacon = _beacon(BeaconKind.Type.AID)
	_check(is_equal_approx(beacon.capture_time, 0.8), "aid: it takes twice as long")
	_player.hp = Balance.HULL_UNIT
	await _capture(beacon)
	_check(_player.hp == Balance.HULL_UNIT + maxi(Balance.HULL_UNIT, Balance.ceil_hull(_player.max_hp * BeaconEffects.AID_REPAIR)), "aid: it repairs some hull")


func _test_corsair() -> void:
	var beacon: RouteBeacon = _beacon(BeaconKind.Type.CORSAIR)
	_route.capture_time = 0.4
	var squads: Array[StringName] = []
	_spawner.squad_spawned.connect(func(squad: SquadData, _at: Vector2) -> void: squads.append(squad.id))
	_check(not beacon.ambush_done, "corsair: quiet at first")
	await _capture(beacon)
	_check(beacon.ambush_done and squads.count(&"scrapper_gang") == 1, "corsair: one pirate squad halfway")


func _test_orbs() -> void:
	var field := CrystalField.new()
	field.target = _player
	field.spawn_interval = 9999.0
	_run_node.add_child(field)
	field.start()
	await process_frame
	field.clear()
	var taken: Array[int] = []
	field.orb_taken.connect(func(kind: CrystalField.Kind, _at: Vector2) -> void: taken.append(kind))
	var expected: int = 0
	field.spawn_at(_player.global_position, CrystalField.Kind.CORRUPT)
	await _until(func() -> bool: return taken.size() == 1, 2.0)
	_check(field.total_collected == 0, "orbs: the corrupt one never goes below zero")
	for kind: CrystalField.Kind in [CrystalField.Kind.CRYSTAL, CrystalField.Kind.GOLD, CrystalField.Kind.CLUSTER,
			CrystalField.Kind.SWIFT, CrystalField.Kind.VOLATILE, CrystalField.Kind.CORRUPT]:
		var before: int = taken.size()
		field.spawn_at(_player.global_position, kind)
		await _until(func() -> bool: return taken.size() > before, 2.0)
		expected += CrystalField.VALUES[kind]
		_check(field.total_collected == expected, "orbs: %s is worth %d" % [CrystalField.IDS[kind], CrystalField.VALUES[kind]])
	field.spawn_at(_player.global_position + Vector2(200.0, 0.0), CrystalField.Kind.SWIFT)
	await create_timer(0.5).timeout
	_check(field.get_count() == 1 and field.get_positions()[0].distance_to(_player.global_position) > 215.0, "orbs: the swift one runs away")
	var kinds: Dictionary = {}
	for i: int in 500:
		kinds[field._roll_kind(true)] = true
	_check(kinds.size() == CrystalField.Kind.size(), "orbs: every kind can appear")
	field.queue_free()
	# What the event adds: money and a blast.
	var event: Node = (load("res://entities/events/crystals/crystal_harvest_event.tscn") as PackedScene).instantiate()
	event.set(&"context", _run_node.get_node("EventDirector").get(&"context"))
	_run_node.add_child(event)
	var state: Node = root.get_node("GameState")
	var money: int = state.get(&"money")
	event.call(&"_on_orb_taken", CrystalField.Kind.GOLD, _player.global_position)
	_check(int(state.get(&"money")) == money + 5, "orbs: the golden one pays money")
	_spawner.damage_all_enemies(9999, false)
	_spawner.spawn_enemy_at(load("res://data/enemies/turret.tres"), _player.global_position + Vector2(100.0, 0.0))
	var enemy: Enemy = _spawner.get_active_enemies().back()
	var health: int = enemy.health
	event.call(&"_on_orb_taken", CrystalField.Kind.VOLATILE, _player.global_position)
	_check(not enemy.is_active or enemy.health < health, "orbs: the volatile one hurts enemies nearby")
