class_name RunMapData
extends RefCounted
## The map of one stage: rows of MapNodes from the stage's first floor up to
## its boss, and the path the player has taken so far. Built by MapGenerator.

## rows[r] = nodes of row r, sorted by column. The last row is the boss alone.
var rows: Array = []
var columns: int = 5
## Floor number of row 0.
var first_floor: int = 1
var stage: int = 1
## Nodes the player has played, in order.
var path: Array[MapNode] = []


func get_row(row: int) -> Array[MapNode]:
	var result: Array[MapNode] = []
	if row >= 0 and row < rows.size():
		result.assign(rows[row])
	return result


func get_row_count() -> int:
	return rows.size()


func get_last_floor() -> int:
	return first_floor + rows.size() - 1


func has_floor(floor_number: int) -> bool:
	return floor_number >= first_floor and floor_number <= get_last_floor()


func get_node_at(row: int, column: int) -> MapNode:
	for node: MapNode in get_row(row):
		if node.column == column:
			return node
	return null


func get_all_nodes() -> Array[MapNode]:
	var result: Array[MapNode] = []
	for row: Array in rows:
		for node: MapNode in row:
			result.append(node)
	return result


func get_boss() -> MapNode:
	var last: Array[MapNode] = get_row(rows.size() - 1)
	return last[0] if not last.is_empty() else null


func get_current() -> MapNode:
	return path.back() if not path.is_empty() else null


## Nodes the player may pick for `floor_number`: the ones linked to the last
## visited node when it is on the row just below, else the whole row (start
## of the stage, or a floor reached by other means such as the debug panel).
func get_available(floor_number: int) -> Array[MapNode]:
	var row: int = floor_number - first_floor
	var current: MapNode = get_current()
	if current != null and current.row == row - 1 and not current.next.is_empty():
		return current.next.duplicate()
	return get_row(row)


func visit(node: MapNode) -> void:
	if node == null:
		return
	node.visited = true
	path.append(node)


## Counts nodes of each type (tests, debug).
func count_type(type: MapNode.Type) -> int:
	var total: int = 0
	for node: MapNode in get_all_nodes():
		if node.type == type:
			total += 1
	return total
