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

var map: RunMapData
var rng := RandomNumberGenerator.new()
var is_choosing: bool = false

var _viewing: bool = false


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
	map = generator.generate(waves, first, rng)
	map_changed.emit(map)
	return map


## The node for `floor_number`. At the start of a stage the first floor is
## picked at random (they are all plain waves). After that the route opens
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
	elif portals != null:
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
	node_chosen.emit(node)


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
