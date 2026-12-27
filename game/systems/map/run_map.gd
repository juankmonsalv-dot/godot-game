class_name RunMap
extends Node
## The run's route: one map per stage (the floors from one boss to the next).
## Before every floor the run calls `await choose_next(floors, floor_number)`:
## it builds the stage's map when the floor is not on the current one, shows
## the MapScreen with the nodes the player can reach and returns the picked
## MapNode (the game is paused meanwhile). Without a screen it picks the first
## reachable node (tests).

signal map_changed(map: RunMapData)
signal node_chosen(node: MapNode)
## The run finished the floor of `node` (wave cleared, or the peaceful node
## closed). `cleared` is false only if the run ended there.
signal floor_finished(node: MapNode, cleared: bool)
signal star_map_changed(unlocked: bool)

const GROUP: StringName = &"run_map"
## Quest tag of a portal that is the way into a special stage (entry_text).
const ENTRY_TAG: StringName = &"entry"

@export var generator: MapGenerator
## MapScreen (typed loosely: scripts run by tests compile before the autoloads exist).
## In a run it only shows the map to a ship with the star map (M).
@export var screen: CanvasLayer
## RouteDirector: portals in the arena pick the next node.
@export var portals: Node
## Seed for the maps (0 = random). Same seed + same floors = same maps.
@export var map_seed: int = 0
## Longest stage when a floor list has no boss to end it.
@export_range(2, 30) var max_rows: int = 8

## Map rules of single stages (stage number -> MapGenerator) instead of `generator`.
var stage_generators: Dictionary = {}
## Not empty = the next stage starts through one portal with this caption (the
## rift) instead of silently. Used once.
var entry_text: String = ""
## The stage about to start was already reached through a portal (endless floors): no wormhole.
var skip_wormhole: bool = false

## True = every RunMap picks the first reachable node without showing the
## screen and plays it as a plain wave (the boss stays the boss): the old
## floor-after-floor flow, for tests about something else.
static var auto_pick: bool = false

## Star map (legendary item / quest reward): every node is revealed and the
## full map can be opened during the run.
var star_map_unlocked: bool = false:
	set(value):
		star_map_unlocked = value
		star_map_changed.emit(value)
## Callables (node: MapNode, wave: WaveData) -> WaveData that the run applies
## to the wave of every node (quest steps, future modifiers). Return the wave
## itself or a changed copy; never edit the shared .tres.
var wave_modifiers: Array[Callable] = []

## Route items (RouteEffect). Beacons are captured this many times faster.
var beacon_speed: float = 1.0
## Sonda: at the start of every stage, this many of the first portals show
## their place.
var stage_reveals: int = 0
## Brújula de mercader: every set of portals has a shop or a workshop, and
## the compass shows which one.
var guarantee_service: bool = false
## Ruta élite: elite places added to every stage map.
var extra_elites: int = 0
## Ecos del abismo: decision places added to every stage map; their events
## always offer a curse.
var extra_decisions: int = 0
## Ojo del vacío (with star_map_unlocked): portals whose signal was not
## decoded (node.revealed) lead to elite waves.
var void_eye: bool = false

var map: RunMapData
var rng := RandomNumberGenerator.new()
var is_choosing: bool = false

var _viewing: bool = false
## A place of this run was already played (the run's first floor has no way in).
var _has_played: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	if map_seed != 0:
		rng.seed = map_seed
	else:
		rng.randomize()
	if generator == null:
		generator = MapGenerator.new()


## The map that holds `floor_number`, built if needed. `floors` is the run's
## floor list (floor n plays floors[(n - 1) % size]).
func prepare(floors: Array[WaveData], floor_number: int) -> RunMapData:
	if map != null and map.has_floor(floor_number):
		return map
	var first: int = get_stage_start(floors, floor_number)
	var waves: Array[WaveData] = []
	var floor: int = first
	while waves.size() < max_rows:
		var wave: WaveData = get_wave(floors, floor)
		waves.append(wave)
		if wave != null and wave.has_boss():
			break
		floor += 1
	var rules: MapGenerator = get_generator(waves[0].stage if waves[0] != null else 1)
	map = rules.generate(waves, first, rng)
	if extra_elites > 0:
		rules.add_nodes(map, MapNode.Type.ELITE, extra_elites, rng)
	if extra_decisions > 0:
		_mark_echoes(rules.add_nodes(map, MapNode.Type.DECISION, extra_decisions, rng))
	map_changed.emit(map)
	return map


## The node for `floor_number`. At the start of a stage the first floor is
## picked at random (they are all plain waves); after a boss the way there is
## a wormhole (RouteDirector.choose_wormhole). After that the route opens
## portals in the arena (RouteDirector) and waits for the ship to fly into one.
## Without portals it falls back to the map screen (sandbox), and without
## either it takes the first reachable node.
func choose_next(floors: Array[WaveData], floor_number: int) -> MapNode:
	prepare(floors, floor_number)
	var available: Array[MapNode] = map.get_available(floor_number)
	if available.is_empty():
		return null
	var node: MapNode = available[0]
	var current: MapNode = map.get_current()
	var stage_start: bool = current == null or current.row != floor_number - map.first_floor - 1
	if auto_pick:
		if node.type != MapNode.Type.BOSS:
			node.type = MapNode.Type.COMBAT
	elif stage_start:
		node = available[rng.randi_range(0, available.size() - 1)]
		var is_rift: bool = entry_text != ""
		var after_boss: bool = _has_played and not skip_wormhole and _follows_boss(floors, floor_number)
		skip_wormhole = false
		if (is_rift or after_boss) and portals != null:
			if is_rift:
				node.quest_tag = ENTRY_TAG
				node.quest_text = entry_text
			node.revealed = true
			entry_text = ""
			is_choosing = true
			var wave: WaveData = get_wave(floors, floor_number)
			node = await portals.call(&"choose_wormhole", node, wave.stage if wave != null else 1)
			is_choosing = false
			if node == null or not is_inside_tree():
				return node
	elif portals != null:
		if void_eye:
			apply_void_eye(available)
		is_choosing = true
		node = await portals.call(&"choose_portal", available)
		is_choosing = false
		if node == null or not is_inside_tree():
			return node
	elif screen != null:
		is_choosing = true
		var tree: SceneTree = get_tree()
		tree.paused = true
		screen.call(&"open", map, available)
		node = await screen.node_chosen
		is_choosing = false
		if not is_inside_tree():
			return node
		tree.paused = false
	visit(node)
	return node


func _follows_boss(floors: Array[WaveData], floor_number: int) -> bool:
	if floor_number < 2:
		return false
	var before: WaveData = get_wave(floors, floor_number - 1)
	return before != null and before.has_boss()


## The map rules of `stage`.
func get_generator(stage: int) -> MapGenerator:
	return stage_generators.get(stage, generator)


## Shows the whole map without picking (star map). Pauses until closed.
func open_star_map() -> void:
	if screen == null or map == null or screen.get(&"is_open") or get_tree().paused:
		return
	var reachable: Array[MapNode] = get_next_nodes()
	_viewing = true
	get_tree().paused = true
	screen.call(&"preview", map, reachable)


func close_star_map() -> void:
	if not _viewing:
		return
	_viewing = false
	if screen != null:
		screen.call(&"close")
	get_tree().paused = false


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_M and star_map_unlocked:
		if _viewing:
			close_star_map()
		else:
			open_star_map()
		get_viewport().set_input_as_handled()
	elif _viewing and key.physical_keycode == KEY_ESCAPE:
		close_star_map()
		get_viewport().set_input_as_handled()


## Marks `node` as played (choose_next does it; tests and debug may call it).
func visit(node: MapNode) -> void:
	if node == null:
		return
	map.visit(node)
	_has_played = true
	if node.echo and node.type == MapNode.Type.DECISION and is_inside_tree():
		get_tree().call_group(&"decision_director", &"require_curse_option")
	ensure_service()
	if node.row == 0 and stage_reveals > 0:
		_reveal_some(node.next, stage_reveals)
	node_chosen.emit(node)


## Brújula de mercader: if no place after the current one is a shop or a
## workshop, one place (a plain wave first, an elite last) becomes one (a workshop if the current place is
## a shop or the mandatory merchant comes right after). The compass reveals it either way.
func ensure_service() -> void:
	if not guarantee_service or map == null or map.get_current() == null \
			or not get_generator(map.stage).allow_services:
		return
	var current: MapNode = map.get_current()
	var options: Array[MapNode] = current.next
	var found: bool = false
	for node: MapNode in options:
		if node.type == MapNode.Type.SHOP or node.type == MapNode.Type.WORKSHOP:
			node.revealed = true
			found = true
	if found:
		return
	var best: MapNode = null
	for replaced: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.EVENT, MapNode.Type.DECISION,
			MapNode.Type.TREASURE, MapNode.Type.ELITE]:
		for node: MapNode in options:
			if node.type == replaced and node.quest_tag == &"" and (best == null or best.revealed and not node.revealed):
				best = node
		if best != null:
			break
	if best == null:
		return
	var beside_shop: bool = current.type == MapNode.Type.SHOP \
			or best.next.any(func(node: MapNode) -> bool: return node.mandatory)
	best.type = MapNode.Type.WORKSHOP if beside_shop else MapNode.Type.SHOP
	best.revealed = true


## Ruta élite picked mid-run: adds elites to the rest of the current map,
## past the places the ship can already reach. Returns how many were added.
func add_elites(count: int) -> int:
	if map == null or count <= 0:
		return 0
	var current: MapNode = map.get_current()
	var from_row: int = current.row + 2 if current != null else 0
	return generator.add_nodes(map, MapNode.Type.ELITE, count, rng, from_row).size()


## Ecos del abismo picked mid-run: like add_elites, with decision places.
func add_decisions(count: int) -> int:
	if map == null or count <= 0:
		return 0
	var current: MapNode = map.get_current()
	var from_row: int = current.row + 2 if current != null else 0
	var added: Array[MapNode] = generator.add_nodes(map, MapNode.Type.DECISION, count, rng, from_row)
	_mark_echoes(added)
	return added.size()


## Ojo del vacío: every place in `nodes` whose signal was not decoded becomes
## an elite wave (not the boss or a quest step). Returns how many changed.
func apply_void_eye(nodes: Array[MapNode]) -> int:
	var changed: int = 0
	for node: MapNode in nodes:
		if node.revealed or node.mandatory or node.type == MapNode.Type.BOSS or node.quest_tag != &"" \
				or node.type == MapNode.Type.ELITE:
			continue
		node.type = MapNode.Type.ELITE
		node.echo = false
		changed += 1
	return changed


## True if the route should place a beacon for `node`: its place is unknown,
## or the Ojo del vacío needs its signal decoded.
func needs_beacon(node: MapNode) -> bool:
	if node == null:
		return false
	if not is_revealed(node):
		return true
	return void_eye and not node.revealed and node.type != MapNode.Type.BOSS and node.quest_tag == &""


func _mark_echoes(nodes: Array[MapNode]) -> void:
	for node: MapNode in nodes:
		node.echo = true


func _reveal_some(nodes: Array[MapNode], count: int) -> void:
	var hidden: Array[MapNode] = []
	for node: MapNode in nodes:
		if not is_revealed(node):
			hidden.append(node)
	while count > 0 and not hidden.is_empty():
		hidden.pop_at(rng.randi_range(0, hidden.size() - 1)).revealed = true
		count -= 1


## Closes the map without a pick (the ship died, the run ends).
func cancel() -> void:
	_viewing = false
	if portals != null:
		portals.call(&"clear")
	if screen != null and screen.get(&"is_open"):
		screen.call(&"close")
	if is_choosing and is_inside_tree():
		get_tree().paused = false
	is_choosing = false


## First floor of the stage that holds `floor_number`: the floor after the
## previous boss (or floor 1), at most max_rows back.
func get_stage_start(floors: Array[WaveData], floor_number: int) -> int:
	var first: int = maxi(1, floor_number)
	while first > 1 and floor_number - first < max_rows - 1:
		var before: WaveData = get_wave(floors, first - 1)
		if before == null or before.has_boss():
			break
		first -= 1
	return first


static func get_wave(floors: Array[WaveData], floor_number: int) -> WaveData:
	if floors.is_empty():
		return null
	return floors[(maxi(1, floor_number) - 1) % floors.size()]


## Nodes reachable from the node being played (the next floor's portals).
func get_next_nodes() -> Array[MapNode]:
	var current: MapNode = map.get_current() if map != null else null
	if current == null:
		return []
	return current.next.duplicate()


## True if the player knows what `node` is.
func is_revealed(node: MapNode) -> bool:
	return node != null and (star_map_unlocked or node.revealed or node.type == MapNode.Type.BOSS
			or node.quest_tag != &"")


## The wave of `node` after every wave modifier.
func modify_wave(node: MapNode, wave: WaveData) -> WaveData:
	var result: WaveData = wave
	for modifier: Callable in wave_modifiers:
		if modifier.is_valid():
			var changed: Variant = modifier.call(node, result)
			if changed is WaveData:
				result = changed
	return result
