extends SceneTree
## Checks of the secret stage: the three signal fragments, the relic and a whole
## trip through the rift (boss of floor 20, floors 21-24, true ending).
## Run: godot --headless --path game -s res://tests/secret_stage/secret_stage_test.gd
## Exits with code 1 if any check fails.

const TIME_SCALE: float = 10.0

var _failures: int = 0
## Tests that got to their end (a script error cuts one short without failing).
var _finished: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Its own profile: the real one must not win the relic here.
	var profile: Node = root.get_node(^"Profile")
	profile.set(&"file_path", "user://secret_stage_test.json")
	profile.call(&"load_profile")
	profile.call(&"reset")
	_test_data()
	_test_map()
	await _test_fragments()
	await _test_hud_room()
	await _test_relic()
	await _test_trip()
	_check(_finished == 6, "every test ran to its end (%d)" % _finished)
	print("Secret stage: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _data() -> SecretStageData:
	return load(SecretSignal.DATA_PATH) as SecretStageData


func _test_data() -> void:
	var data: SecretStageData = _data()
	_check(data.floors.size() == 4 and data.fragments.size() == SecretSignal.TOTAL and data.hints.size() == SecretSignal.TOTAL,
			"four floors, three fragments, three hints")
	var ok: bool = true
	for wave: WaveData in data.floors:
		ok = ok and wave.stage == 4
	_check(ok, "every floor belongs to stage 4")
	_check(data.floors[3].boss != null and data.floors[3].boss.id == &"singular", "the last one is the true boss")
	var pool: ItemPool = load("res://data/items/item_pool.tres")
	for item: ItemData in pool.items:
		ok = ok and not SecretSignal.is_fragment(item)
	_check(ok, "fragments are not in the item pool")
	_finished += 1


## No shop, workshop or merchant in the secret stage, whatever the seed.
func _test_map() -> void:
	var data: SecretStageData = _data()
	var run_map := RunMap.new()
	run_map.generator = MapGenerator.new()
	run_map.stage_generators[4] = data.generator
	var clean: bool = true
	for i: int in 40:
		run_map.map = null
		run_map.rng.seed = i
		var map: RunMapData = run_map.prepare(data.floors, 1)
		clean = clean and map.stage == 4 and map.get_row_count() == 4
		for node: MapNode in map.get_all_nodes():
			clean = clean and not node.type in [MapNode.Type.SHOP, MapNode.Type.WORKSHOP, MapNode.Type.TREASURE]
	_check(clean, "stage 4 is three floors and a boss, without services")
	run_map.free()
	_finished += 1


func _node(type: MapNode.Type, row: int) -> MapNode:
	var node := MapNode.new()
	node.type = type
	node.row = row
	return node


func _test_fragments() -> void:
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	var run_map := RunMap.new()
	root.add_child(run_map)
	var secret := SecretSignal.new()
	secret.player = player
	secret.run_map = run_map
	root.add_child(secret)
	await physics_frame
	var item: ItemData = load("res://data/items/emp_pulse.tres")

	_check(secret.add_to_boss_offer([item] as Array[ItemData], 2).size() == 1, "a run that starts later has no fragment 1")
	var offer: Array[ItemData] = secret.add_to_boss_offer([item] as Array[ItemData], 1)
	_check(offer.size() == 2, "the stage 1 boss offers the fragment")
	_check(not secret.take_choice(item) and secret.fragments == 0, "a normal item changes nothing")
	_check(secret.get_hint() == "", "no hint before the first fragment")
	_check(secret.take_choice(offer[1]) and secret.fragments == 1, "taking it gives fragment 1")
	_check(secret.add_to_boss_offer([item] as Array[ItemData], 1).size() == 1, "it is not offered twice")

	# Stage 2: a plain wave turns into the marked elite; dodging it is not the end.
	run_map.map = RunMapData.new()
	run_map.map.stage = 2
	for row: int in 7:
		run_map.map.rows.append([_node(MapNode.Type.COMBAT, row)])
	_check(run_map.map.get_row_count() == 7, "test map has 7 rows (%d)" % run_map.map.get_row_count())
	var here: MapNode = run_map.map.get_row(0)[0]
	var shop: MapNode = _node(MapNode.Type.SHOP, 1)
	shop.mandatory = true
	var plain: MapNode = _node(MapNode.Type.COMBAT, 1)
	var dodge: MapNode = _node(MapNode.Type.DECISION, 1)
	var elite: MapNode = _node(MapNode.Type.ELITE, 2)
	here.next.assign([shop, plain, dodge])
	dodge.next.assign([_node(MapNode.Type.COMBAT, 2), elite])
	run_map.node_chosen.emit(here)
	_check(plain.type == MapNode.Type.ELITE and plain.quest_text != "" and shop.quest_tag == &"", "one portal shows the strange signal")
	run_map.node_chosen.emit(dodge)
	_check(plain.quest_tag == &"" and elite.quest_tag == SecretSignal.ELITE_TAG, "dodged: it comes back on the next floor")
	var wave := WaveData.new()
	_check(secret.modify_wave(elite, wave).enemy_health_multiplier > 1.2 and secret.modify_wave(plain, wave) == wave, "only the marked elite is harder")
	run_map.node_chosen.emit(elite)
	run_map.floor_finished.emit(elite, false)
	_check(secret.fragments == 1, "not cleared, no fragment")
	run_map.floor_finished.emit(elite, true)
	_check(secret.fragments == 2, "the marked elite gives fragment 2")

	# Stage 3: a floor without losing hull.
	run_map.map.stage = 3
	run_map.floor_finished.emit(_node(MapNode.Type.SHOP, 1), true)
	_check(secret.fragments == 2, "a floor without enemies does not count")
	player.hp_changed.emit(player.hp - 1, player.max_hp)
	run_map.floor_finished.emit(_node(MapNode.Type.COMBAT, 1), true)
	_check(secret.fragments == 2, "a hit spoils the floor")
	secret.set(&"_was_hit", false)
	player.hull_paid.emit(1)
	player.hp_changed.emit(player.hp - 2, player.max_hp)
	run_map.floor_finished.emit(_node(MapNode.Type.COMBAT, 2), true)
	_check(secret.is_complete(), "a clean floor gives fragment 3 (hull paid is not a hit)")
	for node: Node in [secret, run_map, player]:
		node.free()
	_finished += 1


## The event panel of the HUD moves down while the fragment counter shows.
func _test_hud_room() -> void:
	var hud: CanvasLayer = (load("res://ui/hud/run_hud.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	hud.process_mode = Node.PROCESS_MODE_DISABLED  # no player to show here
	var secret := SecretSignal.new()
	secret.hud = hud
	root.add_child(secret)
	var panel: Control = hud.call(&"get_event_panel")
	var counter: Control = hud.get_node("SignalCounter")
	var top: float = panel.offset_top
	secret.add_fragment()
	panel.show()
	await process_frame
	await process_frame
	_check(counter.visible and panel.offset_top > top, "the event panel makes room for the counter")
	_check(not panel.get_global_rect().intersects(counter.get_global_rect()), "they do not overlap")
	secret.is_rift_open = true
	secret.rift_opened.emit()
	_check(not counter.visible and panel.offset_top == top, "it goes back up when the counter hides")
	secret.queue_free()
	hud.queue_free()
	_finished += 1


## Horizonte de sucesos: waits for enough bullets, eats them and hits back.
func _test_relic() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate()
	player.damage_filters.append(func(_amount: int) -> int: return 0)
	world.add_child(player)
	var spawner := WaveSpawner.new()
	world.add_child(spawner)
	var inventory := ItemInventory.new()
	inventory.player = player
	inventory.spawner = spawner
	world.add_child(inventory)
	await physics_frame
	inventory.add_item(load("res://data/items/event_horizon.tres"))
	var pool: EnemyProjectilePool = spawner.get_projectile_pool()
	_check(pool != null, "bullets exist outside a wave")
	if pool != null:
		for i: int in 2:
			pool.fire(Vector2(150.0, 60.0 * i), Vector2.UP, 1.0, 1, 9.0, Color.RED)
		for i: int in 20:
			await physics_frame
		_check(pool.count_in_radius(player.global_position, 230.0) == 2, "two bullets do not set it off")
		for i: int in 5:
			pool.fire(Vector2(-150.0, 40.0 * i), Vector2.UP, 1.0, 1, 9.0, Color.RED)
		for i: int in 20:
			await physics_frame
		_check(pool.count_in_radius(player.global_position, 230.0) == 0, "seven bullets are swallowed")
	world.free()
	_finished += 1


## The real run: floor 20 with the three fragments, through the rift to the end.
func _test_trip() -> void:
	RunMap.auto_pick = true
	Engine.time_scale = TIME_SCALE
	Engine.max_physics_steps_per_frame = 16
	change_scene_to_file("res://levels/run/run.tscn")
	await process_frame
	await process_frame
	var run: Node = current_scene
	var game_state: Node = root.get_node("GameState")
	var profile: Node = root.get_node_or_null("Profile")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var player: Player = run.get_node("Player")
	var secret: SecretSignal = run.get_node("SecretSignal")
	var tracker: RunTracker = run.get_node("RunTracker")
	var backdrop: PixelBackdrop = run.get_node("Background")
	(run.get_node("EventDirector") as EventDirector).event_chance = 0.0
	run.get_node("DecisionDirector").set(&"chance", 0.0)
	player.damage_filters.append(func(_amount: int) -> int: return 0)
	var normal: Array = run.get(&"floors")
	var length: int = normal.size()
	var true_wins: int = profile.call(&"get_stat", ProfileStats.TRUE_WINS) if profile != null else 0
	var tools: DebugRunTools = DebugRunTools.new(self)
	tools.open_rift()
	_check(secret.is_complete() and int(game_state.get(&"floor_number")) == length, "the Test panel jumps to the last boss with the signal")
	var seen: Dictionary = {}
	var ending: OriginEnding = null
	for i: int in 12000:
		await process_frame
		seen[game_state.get(&"floor_number")] = true
		if spawner.is_running:
			for enemy: Enemy in spawner.get_active_enemies():
				enemy.take_damage(99999)
			var boss: Boss = spawner.current_boss
			if is_instance_valid(boss) and boss.is_fighting:
				boss.apply_damage(ceili(boss.max_health * 0.05))
		elif i % 10 == 0:
			_pick_rewards(run)
		ending = run.get(&"_origin_ending")
		if ending != null:
			break
	_check(secret.is_rift_open and tracker.won, "beating the last boss counts the win and opens the rift")
	_check(normal.size() == length and (run.get(&"floors") as Array).size() == length + 4, "four floors more, the normal list untouched")
	_check(seen.has(length + 1) and seen.has(length + 4), "floors %s" % [seen.keys()])
	_check(ending != null and ending.is_open() and paused, "the true boss brings its own ending")
	_check(backdrop.get(&"_scene") == &"signal_origin", "own backdrop (%s)" % backdrop.get(&"_scene"))
	if ending == null:
		return
	if profile != null:
		_check(profile.call(&"get_stat", ProfileStats.TRUE_WINS) == true_wins + 1, "the true win is counted")
		_check(not (profile.call(&"get_locked_ids", "item:") as Dictionary).has("item:event_horizon"), "the relic is open for later runs")
	_check(ending.find_child("ContinueButton", true, false) != null, "it can be closed")
	ending.closed.emit()
	for i: int in 30:
		await process_frame
	var summary: Node = run.get(&"_summary_screen")
	if summary == null:  # Another piece may offer to go on after a win.
		print("  note: no summary right after the ending")
	else:
		_check(summary.call(&"is_open") and tracker.summary.true_ending, "then the summary of the run")
	Engine.time_scale = 1.0
	_finished += 1


func _pick_rewards(run: Node) -> void:
	var reward: RewardScreen = run.get_node("RewardScreen")
	if reward.visible:
		reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
	var offer: ItemOffer = run.get_node("ItemOffer")
	if offer.is_open and offer.get_screen().visible:
		var card: ItemChoiceCard = offer.get_screen().get_cards()[0]
		if not card.disabled:
			card.emit_signal(&"pressed")
	var key_screen: KeyFoundScreen = run.get(&"_key_screen") as KeyFoundScreen
	if key_screen != null and key_screen.is_open():
		key_screen.call(&"_close")
