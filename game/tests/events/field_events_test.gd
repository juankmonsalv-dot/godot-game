extends SceneTree
## Automatic checks for the events of issue #209: cargo train, sealed vault,
## abandoned turrets, orbital strike, nests, ring race and frigate assault.
## Each check plays the real run scene with the event forced.
## Run: godot --headless --path game -s res://tests/events/field_events_test.gd [-- --only=nests]
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"
const EVENTS_DIR: String = "res://data/events/"
const IDS: Array[String] = ["cargo_train", "sealed_vault", "abandoned_turrets", "orbital_strike", "nests",
		"ring_race", "frigate_assault"]

var _failures: int = 0
var _finished: bool = false
var _last_result: int = -1  # -1 none, 0 failed, 1 succeeded
var _reward: EventReward
var _sounds: Array[StringName] = []


func _initialize() -> void:
	RunMap.auto_pick = true
	_run.call_deferred()


func _run() -> void:
	Engine.max_physics_steps_per_frame = 16
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		only = arg.trim_prefix("--only=") if arg.begins_with("--only=") else only
	_test_pool()
	for id: String in IDS:
		if only == "" or only == id:
			Engine.time_scale = 1.0
			_finished = false
			await call(&"_test_" + id)
			# A script error ends a check early without failing: catch it here.
			_check(_finished, "%s: every check ran" % id)
	print("Field events: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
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


func _start_run(event_id: String) -> Node:
	if current_scene != null:
		current_scene.free()
		await process_frame
	paused = false
	_last_result = -1
	_reward = null
	_sounds.clear()
	var run: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	var director: Node = run.get_node(^"EventDirector")
	director.set(&"forced_event", load(EVENTS_DIR + event_id + ".tres"))
	director.connect(&"event_finished", func(_data: EventData, success: bool) -> void:
		_last_result = 1 if success else 0
		_reward = director.get(&"current_event").get(&"reward"))
	root.add_child(run)
	current_scene = run
	var player: Player = run.get_node(^"Player")
	player.invulnerability_time = 9999.0  # Enemies must not end the test.
	player.take_damage(0)
	player.set(&"_invulnerable_left", 9999.0)
	await _until(func() -> bool: return director.get(&"current_event") != null, 8.0)
	var event: Node = director.get(&"current_event")
	_check(event != null, "%s: event started" % event_id)
	event.connect(&"sound_requested", func(id: StringName, _at: Vector2) -> void: _sounds.append(id))
	return run


func _event(run: Node) -> Node:
	return run.get_node(^"EventDirector").get(&"current_event")


func _spawner(run: Node) -> WaveSpawner:
	return run.get_node(^"WaveSpawner")


func _kill_all(run: Node) -> void:
	for enemy: Enemy in _spawner(run).get_active_enemies():
		enemy.take_damage(9999)


## Kills every enemy until the reward screen shows (the floor ended).
func _clear_floor(run: Node, timeout: float) -> bool:
	Engine.time_scale = 6.0
	var reward: CanvasLayer = run.get_node(^"RewardScreen")
	var end: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < end and not reward.visible:
		_kill_all(run)
		await process_frame
	Engine.time_scale = 1.0
	return reward.visible


## Kills the wave for `seconds` of play and checks that the floor waits for the event.
func _check_floor_waits(run: Node, label: String) -> void:
	var spawner: WaveSpawner = _spawner(run)
	Engine.time_scale = 4.0
	spawner.current_wave = spawner.current_wave
	spawner.set(&"_pending_squads", 0)
	# Some enemies leave others behind when they die: keep at it for a few frames.
	for i: int in 10:
		_kill_all(run)
		await process_frame
	_check(spawner.is_running and spawner.alive_count == 0 and _last_result == -1, label + ": an empty field waits for the event")
	Engine.time_scale = 1.0


func _money() -> int:
	return int(root.get_node(^"GameState").get(&"money"))


func _minerals() -> int:
	return int(root.get_node(^"GameState").get(&"minerals"))


func _test_pool() -> void:
	var pool: EventPool = load(EVENTS_DIR + "event_pool.tres")
	for id: String in IDS:
		var data: EventData = pool.find(StringName(id))
		_check(data != null and data.scene != null, "pool has %s" % id)
	_check(not pool.find(&"frigate_assault").can_appear_on(5, null), "the frigate waits for floor 6")


func _test_cargo_train() -> void:
	var run: Node = await _start_run("cargo_train")
	var event: Node = _event(run)
	_check(not event.get(&"on_track"), "train: the track warns first")
	await _until(func() -> bool: return event.get(&"on_track"), 5.0)
	var locomotive: EventTarget = event.get(&"locomotive")
	var before: Vector2 = locomotive.global_position
	await create_timer(0.3).timeout
	_check(before.distance_to(locomotive.global_position) > 50.0, "train: it moves")
	locomotive.take_damage(9999)
	_check(not locomotive.is_destroyed, "train: the engine is armored")
	# An enemy on the track gets run over.
	var spawner: WaveSpawner = _spawner(run)
	await _until(func() -> bool: return not spawner.get_active_enemies().is_empty(), 8.0)
	var enemy: Enemy = spawner.get_active_enemies()[0]
	enemy.scale_health(100.0)
	var health: int = enemy.health
	enemy.global_position = locomotive.global_position
	await physics_frame
	await physics_frame
	_check(enemy.health < health, "train: it runs over enemies")
	await _check_floor_waits(run, "train")
	var wagons: Array = event.get(&"wagons")
	var money: int = _money()
	var minerals: int = _minerals()
	var hand: CardHand = run.get_node(^"CardHand") if run.has_node(^"CardHand") else run.find_child("CardHand", true, false)
	var cards: int = hand.collection.size()
	for wagon: EventTarget in wagons:
		wagon.take_damage(9999)
	_check(_money() == money + 12, "train: container pays money")
	_check(_minerals() == minerals + 3, "train: tank pays minerals")
	_check(hand.collection.size() == cards + 1, "train: armored wagon gives a card")
	_check(await _clear_floor(run, 15.0), "train: the floor ends once it is looted")
	_check(_last_result == 1, "train: three wagons succeed")
	# Second run: nobody shoots it and it leaves on its own.
	run = await _start_run("cargo_train")
	_check(await _clear_floor(run, 40.0), "train: the floor ends after the last pass")
	_check(_last_result == 0, "train: intact wagons fail")
	_finished = true


func _test_sealed_vault() -> void:
	var run: Node = await _start_run("sealed_vault")
	var event: Node = _event(run)
	var needed: int = event.get(&"kills_needed")
	var center: Vector2 = event.get(&"center")
	_check(needed >= 2 and needed <= 5, "vault: asks for %d kills per lock" % needed)
	var spawner: WaveSpawner = _spawner(run)
	var data: EnemyData = load("res://data/enemies/chaser.tres")
	spawner.enemy_died.emit(data, center + Vector2(600.0, 0.0), true)
	_check(event.get(&"kills") == 0, "vault: kills outside the circle do not count")
	for i: int in needed * 3:
		spawner.enemy_died.emit(data, center + Vector2(50.0, 0.0), true)
	_check(event.get(&"open_locks") == 3, "vault: three locks open")
	_check(_sounds.count(&"vault_lock") == 3, "vault: every lock sounds")
	_check(await _clear_floor(run, 30.0), "vault: floor ends")
	_check(_last_result == 1 and _reward.bonus_items == 1 and _reward.bonus_item_min_rarity == ItemData.Rarity.KEY, "vault: rare item")
	run = await _start_run("sealed_vault")
	(run.get_node(^"Player") as Player).global_position = Vector2(-900.0, -900.0)
	_event(run).set(&"area_radius", 1.0)
	_check(await _clear_floor(run, 30.0) and _last_result == 0, "vault: closed vault fails")
	_finished = true


func _test_abandoned_turrets() -> void:
	var run: Node = await _start_run("abandoned_turrets")
	var turrets: Array = _event(run).get(&"turrets")
	var player: Player = run.get_node(^"Player")
	var spawner: WaveSpawner = _spawner(run)
	var turret: AllyTurret = turrets[0]
	_check(turrets.size() == 3 and not turret.is_on, "turrets: three, switched off")
	turret.take_damage(50.0)
	_check(not turret.is_destroyed, "turrets: nothing hurts them while off")
	player.global_position = turret.global_position
	Engine.time_scale = 4.0
	await _until(func() -> bool: return turret.is_on, 5.0)
	_check(turret.is_on and turret.collision_layer == 1, "turrets: staying close switches it on")
	await _until(func() -> bool: return not spawner.get_active_enemies().is_empty(), 8.0)
	var enemy: Enemy = spawner.get_active_enemies()[0]
	enemy.scale_health(100.0)
	enemy.grant_shield(0, 0)
	var health: int = enemy.health
	enemy.global_position = turret.global_position + Vector2(120.0, 0.0)
	await _until(func() -> bool: return enemy.health < health, 4.0)
	_check(enemy.health < health, "turrets: it shoots enemies")
	for other: AllyTurret in turrets:
		other.max_health = 99999
		other.health = 99999
		other.switch_on()
	_check(await _clear_floor(run, 30.0) and _last_result == 1, "turrets: three alive succeed")
	run = await _start_run("abandoned_turrets")
	turrets = _event(run).get(&"turrets")
	for other: AllyTurret in turrets:
		other.switch_on()
	(turrets[1] as AllyTurret).take_damage(999.0)
	_check((turrets[1] as AllyTurret).is_destroyed, "turrets: enemies can break one")
	_check(await _clear_floor(run, 30.0) and _last_result == 0, "turrets: losing one fails")
	_finished = true


func _test_orbital_strike() -> void:
	var run: Node = await _start_run("orbital_strike")
	var event: Node = _event(run)
	var player: Player = run.get_node(^"Player")
	var spawner: WaveSpawner = _spawner(run)
	var spots: Array = event.get(&"positions")
	await _until(func() -> bool: return not spawner.get_active_enemies().is_empty(), 8.0)
	player.global_position = spots[0]
	await _until(func() -> bool: return (event.get(&"lit") as Array).size() == 1, 2.0)
	_check((event.get(&"lit") as Array).size() == 1, "strike: touching a relay lights it")
	player.global_position = spots[0] + (spots[0] - spots[1]).normalized() * 150.0
	event.set(&"time_left", 0.05)
	await create_timer(0.3).timeout
	_check((event.get(&"lit") as Array).is_empty(), "strike: relays go out when time is up")
	var victim: Enemy = spawner.get_active_enemies()[0]
	victim.scale_health(100.0)
	var health: int = victim.health
	for spot: Vector2 in spots:
		player.global_position = spot
		for frame: int in 3:
			victim.global_position = spot + Vector2(0.0, -250.0)  # Touching the ship would kill it.
			await process_frame
	var camera: Camera2D = run.get_node(^"Camera")
	camera.call(&"snap_to_target")
	await _until(func() -> bool:
		if int(event.get(&"strikes")) == 0:
			victim.global_position = camera.get_screen_center_position() + Vector2(0.0, -250.0)
		return int(event.get(&"strikes")) == 1, 3.0)
	_check(int(event.get(&"strikes")) == 1, "strike: three relays call it")
	_check(victim.health < health, "strike: it bombs the enemies on screen (%d of %d)" % [victim.health, health])
	_check(float(event.get(&"recharge_left")) > 0.0, "strike: relays recharge")
	_check(_sounds.count(&"relay_on") == 4 and _sounds.has(&"orbital_blast"), "strike: it sounds")
	_check(await _clear_floor(run, 30.0) and _last_result == 1 and _reward.minerals == 4, "strike: minerals per strike")
	run = await _start_run("orbital_strike")
	_event(run).set(&"touch_radius", 0.0)
	_check(await _clear_floor(run, 30.0) and _last_result == 0, "strike: no strike, no reward")
	_finished = true


func _test_nests() -> void:
	var run: Node = await _start_run("nests")
	var event: Node = _event(run)
	var nests: Array = event.get(&"nests")
	_check(nests.size() == 3, "nests: three nests")
	(nests[0] as EventTarget).take_damage(1.0)
	_check(not (nests[0] as EventTarget).is_destroyed, "nests: one hit is not enough")
	await _check_floor_waits(run, "nests")
	(nests[0] as EventTarget).take_damage(9999.0)
	event.set(&"elapsed", 24.95)
	var spawner: WaveSpawner = _spawner(run)
	await _until(func() -> bool: return bool(event.get(&"has_hatched")), 2.0)
	_check(spawner.alive_count >= 10, "nests: the two left hatch (%d enemies)" % spawner.alive_count)
	_check(await _clear_floor(run, 15.0), "nests: floor ends")
	_check(_last_result == 1 and _reward.minerals == 3, "nests: minerals for the one destroyed")
	run = await _start_run("nests")
	for nest: EventTarget in _event(run).get(&"nests"):
		nest.take_damage(9999.0)
	_check(await _clear_floor(run, 30.0) and _reward.minerals == 9, "nests: all three pay 9 minerals")
	_finished = true


func _test_ring_race() -> void:
	var run: Node = await _start_run("ring_race")
	var event: Node = _event(run)
	var player: Player = run.get_node(^"Player")
	var spots: Array = event.get(&"positions")
	var inside: bool = true
	var bounds: Rect2 = (run.get_node(^"EventDirector").get(&"context") as EventContext).arena_bounds
	for spot: Vector2 in spots:
		inside = inside and bounds.has_point(spot)
	_check(spots.size() == 8 and inside, "race: eight rings inside the arena")
	await _check_floor_waits(run, "race")
	var speed: float = player.move_speed
	for i: int in 8:
		player.global_position = spots[i]
		await process_frame
		await process_frame
		if i == 0:
			_check(player.move_speed > speed, "race: a ring gives a boost")
		if i == 6:
			_check(int(event.get(&"caught")) == 7, "race: rings are caught in order")
	await create_timer(1.2).timeout
	_check(await _clear_floor(run, 20.0) and _last_result == 1 and _reward.bonus_cards == 1, "race: a perfect race adds a card")
	_check(is_equal_approx(player.move_speed, speed), "race: speed is back to normal")
	run = await _start_run("ring_race")
	_event(run).set(&"ring_radius", 0.0)
	_event(run).set(&"ring_time", 0.2)
	_check(await _clear_floor(run, 30.0) and _last_result == 0, "race: missed rings fail")
	_finished = true


func _test_frigate_assault() -> void:
	var run: Node = await _start_run("frigate_assault")
	var event: Node = _event(run)
	var cannons: Array = event.get(&"cannons")
	_check(cannons.size() == 4, "frigate: four cannons")
	var pool: EnemyProjectilePool = _spawner(run).get_projectile_pool()
	pool.clear()
	await _check_floor_waits(run, "frigate")
	pool.clear()
	Engine.time_scale = 4.0
	await _until(func() -> bool: return pool.active_count > 0, 10.0)
	_check(pool.active_count > 0 and _sounds.has(&"enemy_shot_turret"), "frigate: the cannons shoot")
	for cannon: EventTarget in cannons:
		cannon.take_damage(9999.0)
	_check(await _clear_floor(run, 15.0) and _last_result == 1, "frigate: four cannons destroyed succeed")
	run = await _start_run("frigate_assault")
	_event(run).set(&"speed", 900.0)
	_check(await _clear_floor(run, 30.0) and _last_result == 0, "frigate: it escapes")
	_finished = true
