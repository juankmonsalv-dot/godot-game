extends SceneTree
## Automatic checks for the route map: generator rules on many seeds (every
## node reachable from the first row and leading to the boss, no crossing
## links, type rules), stage boundaries from the real floor list, and the
## node flow inside the real run scene (map screen, wave / decision / shop /
## elite nodes, next stage after the boss).
## Run: godot --headless --path game -s res://tests/map/map_test.gd
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"
const GENERATOR_PATH: String = "res://data/map/map_generator.tres"
const SEEDS: int = 300

var _failures: int = 0
var _floors: Array[WaveData] = []


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var run_scene: PackedScene = load(RUN_SCENE) as PackedScene
	var probe: Node = run_scene.instantiate()
	_floors.assign(probe.get(&"floors"))
	probe.free()
	_test_stages()
	_test_generator_rules()
	_test_available()
	await _test_run_flow()
	print("Route map: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _test_stages() -> void:
	var map := RunMap.new()
	map.generator = load(GENERATOR_PATH) as MapGenerator
	map.rng.seed = 7
	_check(map.get_stage_start(_floors, 1) == 1, "floor 1 starts stage 1")
	_check(map.get_stage_start(_floors, 7) == 1, "boss floor 7 belongs to stage 1")
	_check(map.get_stage_start(_floors, 8) == 8, "floor 8 starts stage 2")
	_check(map.get_stage_start(_floors, 20) == 15, "floor 20 belongs to the stage from 15")
	_check(map.get_stage_start(_floors, 21) == 21, "after floor 20 a new stage starts at 21")
	var data: RunMapData = map.prepare(_floors, 3)
	_check(data.first_floor == 1 and data.get_row_count() == 7, "stage 1 map has floors 1-7 (got %d-%d)" % [data.first_floor, data.get_last_floor()])
	_check(data.get_boss() != null and data.get_boss().type == MapNode.Type.BOSS, "stage 1 ends in a boss node")
	_check(map.prepare(_floors, 5) == data, "same stage reuses the map")
	var stage2: RunMapData = map.prepare(_floors, 8)
	_check(stage2 != data and stage2.first_floor == 8 and stage2.get_last_floor() == 14, "stage 2 map has floors 8-14")
	var stage3: RunMapData = map.prepare(_floors, 15)
	_check(stage3.get_last_floor() == 20 and stage3.stage == 3, "stage 3 map has floors 15-20")
	map.free()


func _test_generator_rules() -> void:
	var generator: MapGenerator = load(GENERATOR_PATH) as MapGenerator
	var stage: Array[WaveData] = []
	for i: int in 7:
		stage.append(_floors[i])
	var errors: Dictionary = {}
	var totals: Dictionary = {}
	var forks: int = 0
	for s: int in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = s + 1
		var map: RunMapData = generator.generate(stage, 1, rng)
		for error: String in _validate(map, generator):
			errors[error] = errors.get(error, 0) + 1
		for node: MapNode in map.get_all_nodes():
			totals[node.type] = totals.get(node.type, 0) + 1
			if node.next.size() > 1:
				forks += 1
	_check(errors.is_empty(), "%d maps follow every rule %s" % [SEEDS, errors])
	for type: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.ELITE, MapNode.Type.EVENT,
			MapNode.Type.DECISION, MapNode.Type.SHOP]:
		_check(totals.get(type, 0) > 0, "type %s appears (%d nodes)" % [MapNode.type_name(type), totals.get(type, 0)])
	_check(forks > SEEDS * 2, "maps have forks (%d in %d maps)" % [forks, SEEDS])
	print("       node counts in %d maps: %s" % [SEEDS, _named(totals)])


func _validate(map: RunMapData, generator: MapGenerator) -> Array[String]:
	var errors: Array[String] = []
	var rows: int = map.get_row_count()
	var boss: MapNode = map.get_boss()
	if map.get_row(rows - 1).size() != 1 or boss.type != MapNode.Type.BOSS:
		errors.append("last row is not one boss")
	var reach_down: Dictionary = {}
	for node: MapNode in map.get_row(0):
		reach_down[node] = true
		if node.type != MapNode.Type.COMBAT:
			errors.append("first row not combat")
	for row: int in rows:
		for node: MapNode in map.get_row(row):
			if node.floor_number != map.first_floor + row:
				errors.append("wrong floor number")
			if row > 0 and node.previous.is_empty():
				errors.append("node without a way in")
			if row < rows - 1 and node.next.is_empty():
				errors.append("dead end")
			for target: MapNode in node.next:
				if target.row != row + 1:
					errors.append("link skips a row")
				if row < rows - 2 and absi(target.column - node.column) > 1:
					errors.append("link moves more than one column")
				if reach_down.has(node):
					reach_down[target] = true
				if node.type == target.type and MapGenerator.NO_REPEAT.has(node.type):
					errors.append("%s twice in a row" % MapNode.type_name(node.type))
			if (node.type == MapNode.Type.ELITE or node.type == MapNode.Type.SHOP) and row < generator.special_min_row:
				errors.append("special too early")
			if node.type == MapNode.Type.ELITE and row == rows - 2:
				errors.append("elite right before the boss")
		# No two links of the same pair of rows cross.
		var links: Array[Vector2i] = []
		for node: MapNode in map.get_row(row):
			if row < rows - 2:
				for target: MapNode in node.next:
					links.append(Vector2i(node.column, target.column))
		for a: Vector2i in links:
			for b: Vector2i in links:
				if (a.x - b.x) * (a.y - b.y) < 0:
					errors.append("crossing links")
	for node: MapNode in map.get_all_nodes():
		if not reach_down.has(node):
			errors.append("node not reachable from the start")
	if map.count_type(MapNode.Type.SHOP) < 1:
		errors.append("no shop")
	if map.count_type(MapNode.Type.ELITE) < 1:
		errors.append("no elite")
	return errors


func _test_available() -> void:
	var generator: MapGenerator = load(GENERATOR_PATH) as MapGenerator
	var stage: Array[WaveData] = []
	for i: int in 7:
		stage.append(_floors[i])
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var map: RunMapData = generator.generate(stage, 1, rng)
	_check(map.get_available(1) == map.get_row(0), "at the start every first-row node is available")
	var first: MapNode = map.get_row(0)[0]
	map.visit(first)
	_check(map.get_available(2) == first.next, "after a node only its links are available")
	_check(map.get_available(4) == map.get_row(3), "a floor reached another way offers its whole row")


func _test_run_flow() -> void:
	var run: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	(run.get_node("RunMap") as RunMap).map_seed = 99
	root.add_child(run)
	current_scene = run
	var map: RunMap = run.get_node("RunMap")
	var screen: MapScreen = run.get_node("MapScreen")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var state: Node = root.get_node("GameState")
	await process_frame
	await process_frame
	_check(screen.is_open and paused, "the map opens (paused) when the run starts")
	_check(not spawner.is_running, "no wave before a node is chosen")
	_check(screen.get_view().available.size() == map.map.get_row(0).size(), "every first-row node can be picked")
	_check(not screen.choose(map.map.get_boss()), "the boss cannot be picked from the start")
	var first: MapNode = screen.get_view().available[0]
	_check(screen.choose(first), "picking a first-row node")
	await process_frame
	_check(not screen.is_open and not paused, "the map closes and the game runs")
	_check(first.visited and map.map.get_current() == first, "the node is marked as visited")
	await create_timer(2.0).timeout
	_check(spawner.is_running, "a wave node starts its wave")

	# Decision node: the decision screen, no wave, then the map for the next floor.
	await _finish_wave(run)
	var next_floor: int = int(state.get(&"floor_number"))
	await _wait_for(func() -> bool: return screen.is_open, 5.0)
	_check(screen.is_open and next_floor == 2, "after the reward the map opens for floor 2")
	var decision := _force_type(screen, MapNode.Type.DECISION)
	screen.choose(decision)
	var decisions: DecisionScreen = run.get_node("DecisionScreen")
	await _wait_for(func() -> bool: return decisions.is_open, 3.0)
	_check(decisions.is_open, "a decision node opens the decision screen")
	var choice: Button = _first_enabled_choice(decisions)
	if choice != null:
		choice.pressed.emit()
	await process_frame
	(decisions.get_node("%ContinueButton") as Button).pressed.emit()
	await _wait_for(func() -> bool: return screen.is_open, 3.0)
	_check(int(state.get(&"floor_number")) == 3 and screen.is_open, "after the decision the map opens for floor 3")
	_check(not spawner.is_running, "the decision node had no wave")

	# Shop node: the merchant, no enemies; leaving through its gate ends the floor.
	var shop := _force_type(screen, MapNode.Type.SHOP)
	screen.choose(shop)
	var events: EventDirector = run.get_node("EventDirector")
	await _wait_for(func() -> bool: return events.current_data != null, 3.0)
	_check(events.current_data != null and events.current_data.id == &"merchant", "a shop node brings the merchant")
	var event_node: Node = events.current_event
	await _wait_for(func() -> bool: return event_node.get(&"exit_gate") != null and (event_node.get(&"exit_gate") as Node2D).visible, 4.0)
	var gate: Node2D = event_node.get(&"exit_gate")
	var player: Player = run.get_node("Player")
	player.global_position = gate.global_position
	await _wait_for(func() -> bool: return screen.is_open, 6.0)
	_check(int(state.get(&"floor_number")) == 4 and screen.is_open, "leaving the shop opens the map for floor 4 (no reward screen)")

	# Elite node: harder wave, extra loot.
	var elite := _force_type(screen, MapNode.Type.ELITE)
	screen.choose(elite)
	await _wait_for(func() -> bool: return spawner.is_running, 4.0)
	var wave: WaveData = spawner.current_wave
	_check(wave != null and wave.enemy_health_multiplier > _floors[3].enemy_health_multiplier
			and wave.affix_chance > _floors[3].affix_chance, "elite wave is tougher and has variants")
	_check(spawner.is_running, "elite node starts a wave")

	# Debug jump to the boss floor: the map keeps working, and after the boss the next stage opens.
	await _finish_wave(run)
	await _wait_for(func() -> bool: return screen.is_open, 5.0)
	var rest: int = 7 - int(state.get(&"floor_number"))
	for i: int in rest:
		var node: MapNode = screen.get_view().available[0]
		node.type = MapNode.Type.COMBAT
		screen.choose(node)
		await _wait_for(func() -> bool: return spawner.is_running, 4.0)
		await _finish_wave(run)
		await _wait_for(func() -> bool: return screen.is_open, 5.0)
	_check(int(state.get(&"floor_number")) == 7 and screen.get_view().available == [map.map.get_boss()],
			"every path leads to the boss on floor 7")
	screen.choose(map.map.get_boss())
	await _wait_for(func() -> bool: return spawner.is_running, 4.0)
	await _finish_wave(run)
	await _wait_for(func() -> bool: return screen.is_open, 5.0)
	_check(map.map.first_floor == 8 and map.map.stage == 2, "after the boss the stage 2 map opens")
	run.queue_free()
	await process_frame


## Clears the wave: kills every enemy (and the boss), takes the first card and
## flies into the first item offered.
func _finish_wave(run: Node) -> void:
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var reward: RewardScreen = run.get_node("RewardScreen")
	var offer: ItemOffer = run.get_node("ItemOffer")
	var player: Player = run.get_node("Player")
	player.invulnerability_time = 999.0
	var deadline: float = Time.get_ticks_msec() + 60000.0
	Engine.time_scale = 10.0
	while Time.get_ticks_msec() < deadline:
		player.heal(999)
		if spawner.is_running:
			spawner.call(&"finish_wave")
		if reward.visible:
			reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
		if offer.is_open and not offer.get_pickups().is_empty():
			player.global_position = offer.get_pickups()[0].global_position
		if (run.get_node("MapScreen") as MapScreen).is_open:
			break
		await process_frame
	Engine.time_scale = 1.0


func _wait_for(condition: Callable, seconds: float) -> void:
	var deadline: float = Time.get_ticks_msec() + seconds * 1000.0
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame


## Makes the first reachable node a node of `type` (the seed decides the rest).
func _force_type(screen: MapScreen, type: MapNode.Type) -> MapNode:
	var node: MapNode = screen.get_view().available[0]
	node.type = type
	return node


func _first_enabled_choice(decisions: DecisionScreen) -> Button:
	for child: Node in decisions.get_node("%Choices").get_children():
		var button: Button = child as Button
		if button != null and not button.disabled:
			return button
	return null


func _named(totals: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for type: int in totals:
		parts.append("%s %d" % [MapNode.type_name(type as MapNode.Type), totals[type]])
	return ", ".join(parts)
