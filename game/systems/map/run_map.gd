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
@export var screen: CanvasLayer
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


func _ready() -> void:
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


## Shows the map and waits for the player's pick for `floor_number`.
func choose_next(floors: Array[WaveData], floor_number: int) -> MapNode:
	prepare(floors, floor_number)
	var available: Array[MapNode] = map.get_available(floor_number)
	if available.is_empty():
		return null
	var node: MapNode = available[0]
	if screen != null and not auto_pick:
		is_choosing = true
		var tree: SceneTree = get_tree()
		tree.paused = true
		screen.call(&"open", map, available)
		node = await screen.node_chosen
		is_choosing = false
		if not is_inside_tree():
			return node
		tree.paused = false
	elif auto_pick and node.type != MapNode.Type.BOSS:
		node.type = MapNode.Type.COMBAT
	visit(node)
	return node


## Marks `node` as played (choose_next does it; tests and debug may call it).
func visit(node: MapNode) -> void:
	if node == null:
		return
	map.visit(node)
	node_chosen.emit(node)


## Closes the map without a pick (the ship died, the run ends).
func cancel() -> void:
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
