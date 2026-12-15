class_name MapGenerator
extends Resource
## Builds the map of one stage (RunMapData) from its floors. Rules are data:
## edit data/map/map_generator.tres, no code needed.
##
## How: `paths` walks go up from the first row to the row before the boss, one
## column left, straight or right per row, never crossing each other. The nodes
## they touch make the map; every node of the last walked row links to the boss,
## so every path ends there. Row 0 is always a plain wave. The other rows get a
## type by weight, with rules: elites and shops only from `special_min_row`, no
## elite right before the boss, no shop/elite/decision twice in a row on a path,
## and nodes reachable from the same node try not to repeat a type (so every
## fork is a real choice). Finally the map gets at least `min_shops` shops and
## `min_elites` elites when some node can take them.
## Fixed rows (set before the weighted types, every node of the row): the row
## right before the boss is a workshop (repair or upgrade a card before the
## fight) and the row at `treasure_row_fraction` of the stage is a treasure.

## Grid width. The boss sits in the middle column.
@export_range(2, 9) var columns: int = 5
## Walks from bottom to top. More walks = more nodes and forks.
@export_range(1, 8) var paths: int = 4
## Type weights for rows after the first.
@export var combat_weight: float = 0.45
@export var event_weight: float = 0.22
@export var decision_weight: float = 0.15
@export var elite_weight: float = 0.1
@export var shop_weight: float = 0.08
## First row (0-based) that may have elites and shops.
@export_range(0, 10) var special_min_row: int = 2
@export_range(0, 5) var min_shops: int = 1
@export_range(0, 5) var min_elites: int = 1
## Every node of the row right before the boss is a workshop.
@export var workshop_before_boss: bool = true
## Treasure row as a fraction of the walked rows (0.5 = middle of the stage).
## Negative = no treasure row. Never row 0 nor the workshop row.
@export_range(-1.0, 1.0) var treasure_row_fraction: float = 0.5

## Types that never repeat on two consecutive nodes of a path.
const NO_REPEAT: Array[MapNode.Type] = [MapNode.Type.ELITE, MapNode.Type.SHOP, MapNode.Type.DECISION]
## Types only placed by the fixed-row rules (never picked by weight).
const FIXED_TYPES: Array[MapNode.Type] = [MapNode.Type.WORKSHOP, MapNode.Type.TREASURE]


## The map of a stage whose floors are `waves` (the last one should have the
## boss), starting at `first_floor`.
func generate(waves: Array[WaveData], first_floor: int, rng: RandomNumberGenerator) -> RunMapData:
	var map := RunMapData.new()
	map.columns = columns
	map.first_floor = first_floor
	map.stage = waves[0].stage if not waves.is_empty() and waves[0] != null else 1
	var row_count: int = maxi(1, waves.size())
	for i: int in row_count:
		map.rows.append([])
	var last_wave: WaveData = waves.back() if not waves.is_empty() else null
	var boss_type: MapNode.Type = MapNode.Type.BOSS if last_wave != null and last_wave.has_boss() else MapNode.Type.COMBAT
	var boss := MapNode.new(boss_type, row_count - 1, columns / 2)
	map.rows[row_count - 1] = [boss]
	if row_count >= 2:
		_build_paths(map, row_count - 1, rng)
		for node: MapNode in map.get_row(row_count - 2):
			node.connect_to(boss)
		_assign_types(map, rng)
	for node: MapNode in map.get_all_nodes():
		node.floor_number = first_floor + node.row
	return map


## Walks `paths` times through rows 0..walk_rows-1 and creates the nodes and links.
func _build_paths(map: RunMapData, walk_rows: int, rng: RandomNumberGenerator) -> void:
	# edges[r] = Vector2i(from_column, to_column) between rows r and r + 1.
	var edges: Array = []
	for r: int in walk_rows:
		edges.append([])
	var nodes: Dictionary = {}
	var first_start: int = -1
	for p: int in paths:
		var column: int = rng.randi_range(0, columns - 1)
		if p == 1 and columns > 1:
			while column == first_start:
				column = rng.randi_range(0, columns - 1)
		if p == 0:
			first_start = column
		_touch(nodes, map, 0, column)
		for r: int in walk_rows - 1:
			var next_column: int = _pick_step(column, edges[r], rng)
			var from_node: MapNode = _touch(nodes, map, r, column)
			var to_node: MapNode = _touch(nodes, map, r + 1, next_column)
			from_node.connect_to(to_node)
			var edge := Vector2i(column, next_column)
			if not (edges[r] as Array).has(edge):
				(edges[r] as Array).append(edge)
			column = next_column
	for r: int in walk_rows:
		var row: Array = map.rows[r]
		row.sort_custom(func(a: MapNode, b: MapNode) -> bool: return a.column < b.column)
		for node: MapNode in row:
			node.next.sort_custom(func(a: MapNode, b: MapNode) -> bool: return a.column < b.column)


## Next column: left, straight or right, without crossing a link already made.
## Straight never crosses (links only move one column).
func _pick_step(column: int, row_edges: Array, rng: RandomNumberGenerator) -> int:
	var options: Array[int] = [column - 1, column, column + 1]
	while not options.is_empty():
		var candidate: int = options.pop_at(rng.randi_range(0, options.size() - 1))
		if candidate < 0 or candidate >= columns:
			continue
		var crosses: bool = false
		for edge: Vector2i in row_edges:
			if (edge.x - column) * (edge.y - candidate) < 0:
				crosses = true
				break
		if not crosses:
			return candidate
	return column


func _touch(nodes: Dictionary, map: RunMapData, row: int, column: int) -> MapNode:
	var key := Vector2i(row, column)
	if nodes.has(key):
		return nodes[key]
	var node := MapNode.new(MapNode.Type.COMBAT, row, column)
	nodes[key] = node
	(map.rows[row] as Array).append(node)
	return node


func _assign_types(map: RunMapData, rng: RandomNumberGenerator) -> void:
	var last_walked: int = map.get_row_count() - 2
	var fixed_rows: Dictionary = {}
	var workshop_row: int = get_workshop_row(map.get_row_count())
	if workshop_row >= 0:
		fixed_rows[workshop_row] = MapNode.Type.WORKSHOP
	var treasure_row: int = get_treasure_row(map.get_row_count())
	if treasure_row >= 0:
		fixed_rows[treasure_row] = MapNode.Type.TREASURE
	for r: int in fixed_rows:
		for node: MapNode in map.get_row(r):
			node.type = fixed_rows[r]
	for r: int in range(1, last_walked + 1):
		if fixed_rows.has(r):
			continue
		for node: MapNode in map.get_row(r):
			node.type = _pick_type(node, last_walked, rng)
	_guarantee(map, MapNode.Type.SHOP, min_shops, last_walked, rng)
	_guarantee(map, MapNode.Type.ELITE, min_elites, last_walked, rng)


## Row of the workshops in a stage of `row_count` rows (boss included), or -1.
## Needs at least 3 rows so row 0 stays a plain wave.
func get_workshop_row(row_count: int) -> int:
	if not workshop_before_boss or row_count < 3:
		return -1
	return row_count - 2


## Row of the treasures, or -1 (disabled, or the stage is too short to keep it
## off row 0 and off the workshop row).
func get_treasure_row(row_count: int) -> int:
	if treasure_row_fraction < 0.0 or row_count < 3:
		return -1
	var last_walked: int = row_count - 2
	var row: int = clampi(int(float(last_walked) * treasure_row_fraction + 0.5), 1, last_walked)
	if row == get_workshop_row(row_count):
		row -= 1
	return row if row >= 1 else -1


func _pick_type(node: MapNode, last_walked: int, rng: RandomNumberGenerator) -> MapNode.Type:
	var weights: Dictionary = {}
	for type: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.EVENT, MapNode.Type.DECISION,
			MapNode.Type.ELITE, MapNode.Type.SHOP]:
		if _allowed(node, type, last_walked):
			weights[type] = _weight(type)
	# Forks are choices: avoid what the sibling nodes already are, if possible.
	var sibling_types: Array[MapNode.Type] = []
	for parent: MapNode in node.previous:
		for sibling: MapNode in parent.next:
			if sibling != node and sibling.row == node.row and sibling.column < node.column:
				sibling_types.append(sibling.type)
	var varied: Dictionary = {}
	for type: MapNode.Type in weights:
		if not sibling_types.has(type):
			varied[type] = weights[type]
	if _total(varied) > 0.0:
		weights = varied
	return _weighted(weights, rng)


func _allowed(node: MapNode, type: MapNode.Type, last_walked: int) -> bool:
	if node.row == 0:
		return type == MapNode.Type.COMBAT
	if (type == MapNode.Type.ELITE or type == MapNode.Type.SHOP) and node.row < special_min_row:
		return false
	if type == MapNode.Type.ELITE and node.row == last_walked:
		return false
	if NO_REPEAT.has(type):
		for other: MapNode in node.previous:
			if other.type == type:
				return false
		for other: MapNode in node.next:
			if other.type == type:
				return false
	return true


## Turns plain waves into `type` until the map has `minimum` of them.
func _guarantee(map: RunMapData, type: MapNode.Type, minimum: int, last_walked: int,
		rng: RandomNumberGenerator) -> void:
	var missing: int = minimum - map.count_type(type)
	if missing <= 0:
		return
	# Plain waves first, then events, then decisions.
	for replaced: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.EVENT, MapNode.Type.DECISION]:
		var candidates: Array[MapNode] = []
		for node: MapNode in map.get_all_nodes():
			if node.type == replaced and node.row > 0 and node.row <= last_walked:
				candidates.append(node)
		while missing > 0 and not candidates.is_empty():
			var node: MapNode = candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
			if not _allowed(node, type, last_walked):
				continue
			node.type = type
			missing -= 1
		if missing <= 0:
			return


func _weight(type: MapNode.Type) -> float:
	match type:
		MapNode.Type.EVENT:
			return event_weight
		MapNode.Type.DECISION:
			return decision_weight
		MapNode.Type.ELITE:
			return elite_weight
		MapNode.Type.SHOP:
			return shop_weight
	return combat_weight


func _total(weights: Dictionary) -> float:
	var total: float = 0.0
	for type: MapNode.Type in weights:
		total += float(weights[type])
	return total


func _weighted(weights: Dictionary, rng: RandomNumberGenerator) -> MapNode.Type:
	var total: float = _total(weights)
	if total <= 0.0:
		return MapNode.Type.COMBAT
	var roll: float = rng.randf() * total
	for type: MapNode.Type in weights:
		roll -= float(weights[type])
		if roll <= 0.0:
			return type
	return MapNode.Type.COMBAT
