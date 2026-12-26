class_name MapGenerator
extends Resource
## Builds the map of one stage (RunMapData) from its floors. Rules are data:
## edit data/map/map_generator.tres, no code needed.
##
## How: `paths` walks go up from the first row to the row before the boss, one
## column left, straight or right per row, never crossing each other. The nodes
## they touch make the map; every node of the last walked row links to the boss,
## so every path ends there. Row 0 is always a plain wave. The other rows get a
## type by weight, with rules: one row of the second half is the stage's mandatory
## merchant (every node a shop, so no path avoids it); elites and shops only from `special_min_row`, no
## elite right before the boss, no shop/elite/decision twice in a row on a path,
## and nodes reachable from the same node try not to repeat a type (so every
## fork is a real choice). Finally the map gets at least `min_shops` shops and
## `min_elites` elites when some node can take them.

## Grid width. The boss sits in the middle column.
@export_range(2, 9) var columns: int = 5
## Walks from bottom to top. More walks = more nodes and forks.
@export_range(1, 8) var paths: int = 4
## Type weights for rows after the first.
@export var combat_weight: float = 0.4
@export var event_weight: float = 0.2
@export var decision_weight: float = 0.13
@export var elite_weight: float = 0.1
@export var shop_weight: float = 0.07
@export var workshop_weight: float = 0.06
@export var treasure_weight: float = 0.04
## First row (0-based) that may have elites and shops.
@export_range(0, 10) var special_min_row: int = 2
## Every stage has one row where all nodes are the merchant: the middle floor
## (floor 4 of 7) or up to `merchant_extra_rows` floors later, picked at random,
## with at least one floor between it and the boss.
@export var mandatory_merchant: bool = true
@export_range(0, 5) var merchant_extra_rows: int = 1
@export_range(0, 5) var min_shops: int = 1
@export_range(0, 5) var min_elites: int = 1
## Workshops placed first on the row right before the boss.
@export_range(0, 5) var min_workshops: int = 1
## False = items cannot add a shop or a workshop either (secret stage).
@export var allow_services: bool = true

## Types that never repeat on two consecutive nodes of a path.
const NO_REPEAT: Array[MapNode.Type] = [MapNode.Type.ELITE, MapNode.Type.SHOP, MapNode.Type.DECISION,
		MapNode.Type.WORKSHOP, MapNode.Type.TREASURE]
## Types that only appear from special_min_row on.
const LATE: Array[MapNode.Type] = [MapNode.Type.ELITE, MapNode.Type.SHOP, MapNode.Type.WORKSHOP,
		MapNode.Type.TREASURE]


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
	# Before the other types, so the rows next to it follow the no-repeat rule.
	var merchant_row: int = _pick_merchant_row(map.get_row_count(), rng)
	for node: MapNode in map.get_row(merchant_row):
		node.type = MapNode.Type.SHOP
		node.mandatory = true
		node.revealed = true
	for r: int in range(1, last_walked + 1):
		if r == merchant_row:
			continue
		for node: MapNode in map.get_row(r):
			node.type = _pick_type(node, last_walked, rng)
	# Elites first: they have the fewest rows (never next to the boss).
	_guarantee(map, MapNode.Type.ELITE, min_elites, last_walked, rng)
	_guarantee(map, MapNode.Type.WORKSHOP, min_workshops, last_walked, rng, last_walked)
	_guarantee(map, MapNode.Type.SHOP, min_shops, last_walked, rng)


## Row (0-based) of the mandatory merchant, or -1 if the stage is too short.
func _pick_merchant_row(row_count: int, rng: RandomNumberGenerator) -> int:
	var middle: int = row_count / 2
	if not mandatory_merchant or middle < special_min_row or middle > row_count - 2:
		return -1
	var latest: int = maxi(middle, mini(middle + merchant_extra_rows, row_count - 3))
	return rng.randi_range(middle, latest)


## Turns up to `count` more plain waves (then events) into `type`, from row
## `from_row` on, following the type rules. Visited nodes, quest steps and
## the boss never change. Returns the changed nodes (items: Ruta élite,
## Ecos del abismo).
func add_nodes(map: RunMapData, type: MapNode.Type, count: int, rng: RandomNumberGenerator,
		from_row: int = 0) -> Array[MapNode]:
	var last_walked: int = map.get_row_count() - 2
	var changed: Array[MapNode] = []
	for replaced: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.EVENT]:
		var candidates: Array[MapNode] = []
		for node: MapNode in map.get_all_nodes():
			if node.type == replaced and node.row > 0 and node.row >= from_row and node.row <= last_walked \
					and not node.visited and node.quest_tag == &"":
				candidates.append(node)
		while changed.size() < count and not candidates.is_empty():
			var node: MapNode = candidates.pop_at(rng.randi_range(0, candidates.size() - 1))
			if not _allowed(node, type, last_walked):
				continue
			node.type = type
			changed.append(node)
		if changed.size() >= count:
			break
	return changed


func _pick_type(node: MapNode, last_walked: int, rng: RandomNumberGenerator) -> MapNode.Type:
	var weights: Dictionary = {}
	for type: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.EVENT, MapNode.Type.DECISION,
			MapNode.Type.ELITE, MapNode.Type.SHOP, MapNode.Type.WORKSHOP, MapNode.Type.TREASURE]:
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
	if LATE.has(type) and node.row < special_min_row:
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
## `preferred_row` >= 0 tries that row before the others.
func _guarantee(map: RunMapData, type: MapNode.Type, minimum: int, last_walked: int,
		rng: RandomNumberGenerator, preferred_row: int = -1) -> void:
	var missing: int = minimum - map.count_type(type)
	if missing <= 0:
		return
	# Plain waves first, then events, decisions, treasures and workshops; the preferred row first.
	var passes: Array[Vector2i] = []
	for replaced: MapNode.Type in [MapNode.Type.COMBAT, MapNode.Type.EVENT, MapNode.Type.DECISION,
			MapNode.Type.TREASURE, MapNode.Type.WORKSHOP]:
		if replaced == type:
			continue
		if preferred_row >= 0:
			passes.append(Vector2i(replaced, preferred_row))
		passes.append(Vector2i(replaced, -1))
	for pass_rule: Vector2i in passes:
		var replaced: int = pass_rule.x
		var candidates: Array[MapNode] = []
		for node: MapNode in map.get_all_nodes():
			if node.type == replaced and node.row > 0 and node.row <= last_walked \
					and (pass_rule.y < 0 or node.row == pass_rule.y):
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
		MapNode.Type.WORKSHOP:
			return workshop_weight
		MapNode.Type.TREASURE:
			return treasure_weight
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
