extends SceneTree
## Automatic checks for the objective and encounter events: defend the core,
## crystal harvest, survive, wandering merchant, ship in distress and the
## unstable portal. Each check plays the real run scene with the event forced.
## Run: godot --headless --path game -s res://tests/events/objective_events_test.gd [-- --only=defend_core]
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"
const CHECKS: Array[String] = ["defend_core_fail", "defend_core_success", "crystal_harvest", "survive",
		"merchant", "distress", "portal_rift", "portal_collapse"]
const EVENTS_DIR: String = "res://data/events/"

var _failures: int = 0
var _last_result: int = -1  # -1 none, 0 failed, 1 succeeded


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	_run.call_deferred()


func _run() -> void:
	Engine.max_physics_steps_per_frame = 16
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		only = arg.trim_prefix("--only=") if arg.begins_with("--only=") else only
	_test_pool()
	for check: String in CHECKS:
		if only == "" or check.begins_with(only):
			Engine.time_scale = 4.0
			await call(&"_test_" + check)
	print("Objective events: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _seconds(time: float) -> void:
	var end: int = Time.get_ticks_msec() + int(time * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


## Waits until `condition` is true or `timeout` real seconds pass.
func _until(condition: Callable, timeout: float) -> bool:
	var end: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return condition.call()


## Loads the run with `event_id` forced on every floor and waits for it to start.
func _start_run(event_id: String) -> Node:
	if current_scene != null:
		current_scene.queue_free()
		await process_frame
	paused = false
	_last_result = -1
	var run: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	var director: Node = run.get_node(^"EventDirector")
	director.set(&"forced_event", load(EVENTS_DIR + event_id + ".tres"))
	director.connect(&"event_finished", func(_data: EventData, success: bool) -> void: _last_result = 1 if success else 0)
	root.add_child(run)
	current_scene = run
	var player: Player = run.get_node(^"Player")
	player.invulnerability_time = 9999.0  # Enemies must not end the test.
	player.take_damage(0)
	await _until(func() -> bool: return director.get(&"current_event") != null, 5.0)
	_check(director.get(&"current_event") != null, "%s: event started" % event_id)
	return run


## The running FloorEvent (typed as Node: FloorEvent pulls in RunHud, which
## uses the GameState autoload by name and cannot compile in -s scripts).
func _event(run: Node) -> Node:
	return run.get_node(^"EventDirector").get(&"current_event")


func _kill_all(run: Node) -> void:
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	for enemy: Enemy in spawner.get_active_enemies():
		enemy.take_damage(9999)


## Kills every enemy until the reward screen shows (the floor ended).
func _clear_floor(run: Node, timeout: float) -> bool:
	var reward: RewardScreen = run.get_node(^"RewardScreen")
	var end: int = Time.get_ticks_msec() + int(timeout * 1000.0)
	while Time.get_ticks_msec() < end and not reward.visible:
		_kill_all(run)
		await process_frame
	return reward.visible


func _test_pool() -> void:
	var pool: EventPool = load(EVENTS_DIR + "event_pool.tres")
	var ids: Array[StringName] = []
	for event: EventData in pool.events:
		ids.append(event.id)
	for id: StringName in [&"defend_core", &"crystal_harvest", &"survive", &"merchant", &"distress", &"unstable_portal"]:
		_check(id in ids, "pool has %s" % id)
		var data: EventData = load(EVENTS_DIR + String(id) + ".tres")
		_check(data.scene != null and data.scene.instantiate().has_method(&"begin"), "%s scene is a FloorEvent" % id)


func _test_defend_core_fail() -> void:
	Engine.time_scale = 4.0
	var run: Node = await _start_run("defend_core")
	var event: Node = _event(run)
	var core: DefenseCore = event.get(&"core")
	var player: Player = run.get_node(^"Player")
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	spawner.hold_clear = true
	await _until(func() -> bool: return not spawner.get_active_enemies().is_empty(), 10.0)
	var enemies: Array[Enemy] = spawner.get_active_enemies()
	_check(not enemies.is_empty() and enemies[0].get_target() == player, "core: the wave goes for the ship")
	var start: Vector2 = core.global_position
	event.set(&"raid_left", 0.0)
	await _until(func() -> bool: return (event.get(&"thieves") as Array).size() >= 2, 5.0)
	var thieves: Array = (event.get(&"thieves") as Array).duplicate()
	_check(thieves.size() >= 2, "core: a raid of thieves comes in")
	_check((thieves[0] as Node2D).global_position.distance_to(start) >= 500.0, "core: thieves come from afar")
	await _until(func() -> bool: return core.is_dragged and core.global_position.distance_to(start) > 30.0, 10.0)
	_check(core.is_dragged and core.global_position.distance_to(start) > 30.0, "core: thieves drag it")
	for thief: Variant in thieves:
		thief.take_damage(9999)
	await process_frame
	var left_at: Vector2 = core.global_position
	_check(not core.is_dragged and float(event.get(&"raid_left")) > 1.0, "core: without thieves it is free")
	await _seconds(0.2)
	_check(core.global_position == left_at and _last_result == -1, "core: it stays where they left it")
	event.set(&"raid_left", 0.0)
	await _until(func() -> bool: return core.is_dragged, 10.0)
	core.global_position = core.exit_point.move_toward(core.global_position, 5.0)
	await _until(func() -> bool: return _last_result != -1, 5.0)
	_check(_last_result == 0, "core: taken out of the arena fails the event")
	_check((event.get(&"thieves") as Array).is_empty(), "core: the thieves leave with it")
	_check(not player.is_dead, "core: the ship is still alive")
	spawner.hold_clear = false
	_check(await _clear_floor(run, 30.0), "core: floor still ends when the wave is cleared")


func _test_defend_core_success() -> void:
	var run: Node = await _start_run("defend_core")
	_event(run).set(&"raid_left", 0.0)
	_check(await _clear_floor(run, 30.0), "core: floor ends with a raid alive")
	_check(_last_result == 1, "core: wave cleared with the core inside succeeds")


func _test_crystal_harvest() -> void:
	var run: Node = await _start_run("crystal_harvest")
	var event: Node = _event(run)
	var field: CrystalField = event.get(&"field")
	var quota: int = event.get(&"quota")
	var player: Player = run.get_node(^"Player")
	await _until(func() -> bool: return field.get_count() > 0, 5.0)
	_check(field.get_count() > 0, "crystals: crystals appear")
	var far: bool = true
	for p: Vector2 in field.get_positions():
		far = far and p.distance_to(player.global_position) >= field.min_spawn_distance - 1.0
	_check(far, "crystals: never appear on top of the ship")
	for i: int in quota:
		field.spawn_at(player.global_position + Vector2(5.0, 0.0))
	var reward: RewardScreen = run.get_node(^"RewardScreen")
	await _until(func() -> bool: return reward.visible, 5.0)
	_check(_last_result == 1, "crystals: reaching the quota succeeds")
	_check(reward.visible, "crystals: reaching the quota ends the floor")


func _test_survive() -> void:
	var run: Node = await _start_run("survive")
	var event: Node = _event(run)
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	var chance_before: float = spawner.extra_squad_chance
	_check(spawner.timeline_mode == WaveSpawner.TimelineMode.LOOP, "survive: the wave loops")
	event.set(&"elapsed", 31.0)
	await process_frame
	_check(spawner.extra_squad_chance > chance_before, "survive: pressure goes up halfway")
	_kill_all(run)
	await _seconds(0.3)
	_check(_last_result == -1 and spawner.is_running, "survive: clearing the field does not end the floor")
	event.set(&"elapsed", 60.0)
	var reward: RewardScreen = run.get_node(^"RewardScreen")
	await _until(func() -> bool: return reward.visible, 5.0)
	_check(_last_result == 1 and reward.visible, "survive: 60 s ends the floor with success")
	_check(is_equal_approx(spawner.extra_squad_chance, chance_before), "survive: extra squad chance restored")
	_check(spawner.alive_count == 0, "survive: enemies left are removed")


func _test_merchant() -> void:
	var run: Node = await _start_run("merchant")
	var event: Node = _event(run)
	var merchant: Merchant = event.get(&"merchant")
	var player: Player = run.get_node(^"Player")
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	var state: Node = root.get_node(^"GameState")
	_check(merchant.is_in_group(&"neutral"), "merchant: is neutral (homing ignores it)")
	await _until(func() -> bool: return merchant.state == Merchant.State.OPEN, 10.0)
	var stands: Array = event.get(&"_stands")
	_check(stands.size() == 3, "merchant: three items for sale")
	_check(spawner.alive_count == 0, "merchant: no enemies (%d)" % spawner.alive_count)
	# Too poor: nothing happens.
	state.set(&"money", 0)
	var stand: ShopPickup = stands[0]
	var item: ItemData = stand.item
	var price: int = stand.price
	var inventory: ItemInventory = run.get_node(^"ItemInventory")
	player.global_position = stand.global_position
	await _seconds(0.3)
	_check(not inventory.has_item(item.id), "merchant: cannot buy without money")
	player.global_position = merchant.global_position + Vector2(0.0, -300.0)
	await _seconds(0.2)
	state.set(&"money", 500)
	player.global_position = stand.global_position
	await _seconds(0.3)
	_check(inventory.has_item(item.id), "merchant: buying adds the item")
	_check(int(state.get(&"money")) == 500 - price, "merchant: buying costs its price")
	# Stray shots: warnings first, then offended.
	merchant.take_damage(1)
	_check(not merchant.is_offended, "merchant: first hit is a warning")
	await _seconds(0.5)
	merchant.take_damage(1)
	await _seconds(0.5)
	merchant.take_damage(1)
	_check(merchant.is_offended, "merchant: offended after its patience runs out")
	await _seconds(0.2)
	_check((event.get(&"_stands") as Array).is_empty(), "merchant: shop closes when offended")
	_check(spawner.alive_count > 0, "merchant: escorts attack")
	var gate: EventGate = event.get(&"exit_gate")
	player.global_position = gate.global_position
	var reward: RewardScreen = run.get_node(^"RewardScreen")
	await _until(func() -> bool: return reward.visible, 5.0)
	_check(reward.visible, "merchant: exit gate ends the floor")
	_check(_last_result == 0, "merchant: offended merchant = no bonus")
	_check(spawner.alive_count == 0, "merchant: escorts removed at the end")


func _test_distress() -> void:
	var run: Node = await _start_run("distress")
	var event: Node = _event(run)
	var ship: DistressedShip = event.get(&"ship")
	var player: Player = run.get_node(^"Player")
	_check(ship.global_position.distance_to(player.global_position) >= 500.0, "distress: ship appears away from the player")
	var gives_card: bool = event.get(&"gives_card")
	_check((event.get(&"reward").bonus_cards == 1) == gives_card and (event.get(&"reward").bonus_items == 1) != gives_card, "distress: reward is one card or one item")
	ship.rescue_time = 0.5
	player.global_position = ship.global_position + Vector2(60.0, 0.0)
	await _until(func() -> bool: return _last_result != -1, 5.0)
	_check(_last_result == 1, "distress: staying close rescues it")
	var hand: CardHand = run.get_node(^"CardHand")
	var cards_before: int = hand.collection.size()
	_check(await _clear_floor(run, 30.0), "distress: floor ends with the wave")
	if gives_card:
		_check(hand.collection.size() == cards_before + 1, "distress: bonus card added")


func _test_portal_rift() -> void:
	var run: Node = await _start_run("unstable_portal")
	var event: Node = _event(run)
	var portal: EventGate = event.get(&"portal")
	var player: Player = run.get_node(^"Player")
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	await _seconds(0.3)
	_check(spawner.alive_count == 0, "portal: quiet before entering")
	player.global_position = portal.global_position
	await _until(func() -> bool: return event.get(&"in_rift"), 5.0)
	_check(event.get(&"in_rift"), "portal: flying in enters the rift")
	await _until(func() -> bool: return spawner.alive_count > 0, 10.0)
	var enemies: Array[Enemy] = spawner.get_active_enemies()
	if not enemies.is_empty():
		var floor_health: float = spawner.current_wave.enemy_health_multiplier
		_check(floor_health > (event.get(&"context").get(&"wave") as WaveData).enemy_health_multiplier, "portal: rift enemies are tougher")
	var multiplier: float = event.get(&"reward").loot_multiplier
	_check(await _clear_floor(run, 60.0), "portal: clearing the rift ends the floor")
	_check(_last_result == 1, "portal: rift cleared = bonus")
	_check(multiplier >= 2.0, "portal: better loot")


func _test_portal_collapse() -> void:
	var run: Node = await _start_run("unstable_portal")
	var event: Node = _event(run)
	var portal: EventGate = event.get(&"portal")
	portal.time_left = 0.01
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	await _until(func() -> bool: return spawner.alive_count > 0, 15.0)
	_check(spawner.alive_count > 0, "portal: collapsed portal = normal wave")
	_check(await _clear_floor(run, 60.0), "portal: normal wave ends the floor")
	_check(_last_result == 0, "portal: ignoring it gives no bonus")
	Engine.time_scale = 1.0
