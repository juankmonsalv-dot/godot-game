extends SceneTree
## Automatic checks for the route map: generator rules on many seeds (every
## node reachable from the first row and leading to the boss, no crossing
## links, type rules), stage boundaries from the real floor list, and the
## route inside the real run scene (beacons, portals, wave / decision / shop /
## elite places, star map, next stage after the boss).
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
	var short_stage: Array[WaveData] = []
	for i: int in range(14, 20):
		short_stage.append(_floors[i])
	var merchant_floors: Dictionary = {}
	var short_floors: Dictionary = {}
	var errors: Dictionary = {}
	var totals: Dictionary = {}
	var forks: int = 0
	for s: int in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = s + 1
		var map: RunMapData = generator.generate(stage, 1, rng)
		for error: String in _validate(map, generator):
			errors[error] = errors.get(error, 0) + 1
		merchant_floors[_merchant_floor(map)] = true
		var short_map: RunMapData = generator.generate(short_stage, 15, rng)
		for error: String in _validate(short_map, generator):
			errors["short stage: " + error] = errors.get("short stage: " + error, 0) + 1
		short_floors[_merchant_floor(short_map)] = true
		for node: MapNode in map.get_all_nodes():
			totals[node.type] = totals.get(node.type, 0) + 1
			if node.next.size() > 1:
				forks += 1
	_check(errors.is_empty(), "%d maps follow every rule %s" % [SEEDS, errors])
	_check(merchant_floors.size() == 2 and merchant_floors.has(4) and merchant_floors.has(5),
			"7-floor stages: mandatory merchant on floor 4 or 5 %s" % [merchant_floors.keys()])
	_check(short_floors.size() == 1 and short_floors.has(18),
			"stage 3 (floors 15-20): mandatory merchant on floor 18 %s" % [short_floors.keys()])
	for type: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.ELITE, MapNode.Type.EVENT,
			MapNode.Type.DECISION, MapNode.Type.SHOP, MapNode.Type.WORKSHOP, MapNode.Type.TREASURE]:
		_check(totals.get(type, 0) > 0, "type %s appears (%d nodes)" % [MapNode.type_name(type), totals.get(type, 0)])
	_check(forks > SEEDS * 2, "maps have forks (%d in %d maps)" % [forks, SEEDS])
	print("       node counts in %d maps: %s" % [SEEDS, _named(totals)])


## Floor whose nodes are all the mandatory, revealed merchant (0 = none or more than one).
func _merchant_floor(map: RunMapData) -> int:
	var found: int = 0
	for row: int in map.get_row_count():
		if map.get_row(row).all(func(node: MapNode) -> bool:
				return node.type == MapNode.Type.SHOP and node.mandatory and node.revealed):
			if found != 0:
				return 0
			found = map.first_floor + row
	return found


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
			if MapGenerator.LATE.has(node.type) and row < generator.special_min_row:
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
	if map.count_type(MapNode.Type.WORKSHOP) < 1:
		errors.append("no workshop")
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
	run.set(&"stage_keys", null)  # a first boss kill shows the key screen (waits for Enter): tests/meta/ covers it
	var route: RouteDirector = run.get_node("RouteDirector")
	route.beacon_delay = 0.3
	route.capture_time = 0.3
	root.add_child(run)
	current_scene = run
	var map: RunMap = run.get_node("RunMap")
	var screen: MapScreen = run.get_node("MapScreen")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var player: Player = run.get_node("Player")
	var state: Node = root.get_node("GameState")
	player.invulnerability_time = 999.0
	await create_timer(2.0).timeout
	_check(not screen.is_open, "no map screen in the run")
	_check(spawner.is_running and map.map.get_current() != null and map.map.get_current().row == 0,
			"the first floor of the stage starts on its own")

	# Beacons: one per next place; capturing one reveals that place.
	var next: Array[MapNode] = map.get_next_nodes()
	await _wait_for(func() -> bool: return route.beacons.size() == next.size(), 3.0)
	_check(route.beacons.size() == next.size() and next.size() > 0, "a beacon per next place (%d)" % next.size())
	var target: MapNode = route.beacons[0].node if not route.beacons.is_empty() else null
	_check(target != null and not map.is_revealed(target), "next places start unknown")
	if not route.beacons.is_empty():
		player.global_position = route.beacons[0].global_position
	await _wait_for(func() -> bool: return target != null and target.revealed, 3.0)
	_check(target != null and target.revealed, "staying in a beacon reveals its place")

	# Portals: one per next place, revealed or "?".
	await _finish_wave(run)
	_check(route.beacons.is_empty(), "beacons are gone when the wave ends")
	_check(route.is_choosing and route.portals.size() == next.size(), "a portal per next place opens")
	var shown: int = 0
	for portal: RoutePortal in route.portals:
		if portal.revealed:
			shown += 1
	_check(shown == 1, "only the captured place shows what it is (%d shown)" % shown)
	_check(not paused, "the game runs while the portals are open")
	var bounds: Rect2 = (run.get_node("Arena") as Arena).get_bounds()
	var on_edges: bool = true
	for portal: RoutePortal in route.portals:
		var p: Vector2 = portal.global_position
		var near_west: bool = absf(p.x - bounds.position.x - route.portal_inset) < 1.0
		var near_east: bool = absf(bounds.end.x - p.x - route.portal_inset) < 1.0
		var near_north: bool = absf(p.y - bounds.position.y - route.portal_inset) < 1.0
		on_edges = on_edges and (near_west or near_east or near_north)
	_check(on_edges, "portals open on the west, north or east edge (the first jump goes up)")
	var portal_position: Vector2 = route.portals[0].global_position
	var first_target: MapNode = route.portals[0].node
	first_target.type = MapNode.Type.DECISION
	_check(route.portals[0].inward.dot(bounds.get_center() - portal_position) > 0.0, "the gate faces into the arena")
	await process_frame # the gate sees the ship outside it first
	player.global_position = portal_position + route.portals[0].inward * 30.0
	var decisions: DecisionScreen = run.get_node("DecisionScreen")
	await _wait_for(func() -> bool: return decisions.is_open, 4.0)
	_check(map.map.get_current() == first_target, "flying into a portal goes to its place")
	_check(decisions.is_open, "a decision place opens the decision screen")
	var choice: Button = _first_enabled_choice(decisions)
	if choice != null:
		choice.pressed.emit()
	await process_frame
	(decisions.get_node("%ContinueButton") as Button).pressed.emit()
	await _wait_for(func() -> bool: return route.is_choosing, 3.0)
	_check(int(state.get(&"floor_number")) == 3 and route.is_choosing, "after the decision the portals of floor 3 open")
	_check(not spawner.is_running, "the decision place had no wave")

	# Shop place: the shop screen, no enemies; leaving it opens the portals.
	var shop := _force_type(route, MapNode.Type.SHOP)
	route.choose(shop)
	var shop_screen: ShopScreen = run.get_node("ShopScreen")
	await _wait_for(func() -> bool: return shop_screen.is_open, 3.0)
	_check(shop_screen.is_open and paused, "a shop place opens the shop screen (paused)")
	(run.get_node("Shop") as Shop).leave()
	await _wait_for(func() -> bool: return route.is_choosing, 4.0)
	_check(int(state.get(&"floor_number")) == 4 and route.is_choosing, "leaving the shop opens the portals of floor 4")

	# Elite place: harder wave.
	var elite := _force_type(route, MapNode.Type.ELITE)
	route.choose(elite)
	await _wait_for(func() -> bool: return spawner.is_running, 4.0)
	var wave: WaveData = spawner.current_wave
	_check(wave != null and wave.enemy_health_multiplier > _floors[3].enemy_health_multiplier
			and wave.affix_chance > _floors[3].affix_chance, "elite wave is tougher and has variants")

	# Star map: everything revealed, M shows the map.
	map.star_map_unlocked = true
	_check(map.is_revealed(map.map.get_boss()) and map.get_next_nodes().all(map.is_revealed), "the star map reveals every place")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_M
	press.pressed = true
	root.push_input(press)
	await process_frame
	_check(screen.is_open and paused and not screen.get_view().interactive, "M opens the star map (paused, view only)")
	root.push_input(press)
	await process_frame
	_check(not screen.is_open and not paused, "M closes it")
	map.star_map_unlocked = false

	# On to the boss: every path ends there; after it the next stage starts.
	await _finish_wave(run)
	var rest: int = 7 - int(state.get(&"floor_number"))
	for i: int in rest:
		var node: MapNode = _force_type(route, MapNode.Type.COMBAT) if route.portals[0].node.type != MapNode.Type.BOSS else route.portals[0].node
		route.choose(node)
		await _wait_for(func() -> bool: return spawner.is_running, 4.0)
		await _finish_wave(run)
	_check(int(state.get(&"floor_number")) == 7 and route.portals.size() == 1
			and route.portals[0].node == map.map.get_boss(), "every path leads to the boss on floor 7")
	_check(route.portals[0].revealed, "the boss portal is always known")
	route.choose(map.map.get_boss())
	await _wait_for(func() -> bool: return spawner.is_running, 4.0)
	await _finish_wave(run)
	await _wait_for(func() -> bool: return not route.portals.is_empty(), 5.0)
	_check(route.portals.size() == 1 and route.portals[0] is WormholePortal, "after the boss a wormhole opens")
	route.choose(route.portals[0].node)
	await _wait_for(func() -> bool: return spawner.is_running, 5.0)
	_check(map.map.first_floor == 8 and map.map.stage == 2 and map.map.get_current().row == 0,
			"after the boss the stage 2 starts on its own")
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
	var start_floor: int = int(root.get_node("GameState").get(&"floor_number"))
	var deadline: float = Time.get_ticks_msec() + 60000.0
	Engine.time_scale = 10.0
	while Time.get_ticks_msec() < deadline:
		player.heal(999)
		if spawner.is_running:
			spawner.call(&"finish_wave")
		if reward.visible:
			reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
		if offer.is_open and not offer.get_choices().is_empty():
			offer.choose(0)
		var route: RouteDirector = run.get_node("RouteDirector")
		if route.is_choosing and not route.portals.is_empty():
			break
		if int(root.get_node("GameState").get(&"floor_number")) != start_floor and spawner.is_running:
			break
		await process_frame
	Engine.time_scale = 1.0


func _wait_for(condition: Callable, seconds: float) -> void:
	var deadline: float = Time.get_ticks_msec() + seconds * 1000.0
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame


## Makes the first open portal's place a node of `type` (the seed decides the rest).
func _force_type(route: RouteDirector, type: MapNode.Type) -> MapNode:
	var node: MapNode = route.portals[0].node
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
