class_name ItemOffer
extends Node2D
## Places a row of item pickups in the arena. The ship flies into one to take
## it; the others switch off and vanish. Spawned pickups are children of this
## node (leaving ones finish their animation, then free themselves).

signal item_chosen(item: ItemData)

const PICKUP_SCENE: PackedScene = preload("res://entities/items/item_pickup.tscn")

## Distance between neighbouring pickups.
@export var spacing: float = 240.0
## Where the row appears, relative to the position passed to offer().
@export var offset: Vector2 = Vector2(0.0, -260.0)
## Pickups are kept inside this rectangle (global coordinates). Empty = anywhere.
@export var bounds: Rect2 = Rect2()
## No pickup appears closer than this to the position passed to offer() (the
## ship), so it always has room to choose. If the row would land on it (the
## ship is against a wall) the row moves to the other side or toward the middle.
@export var min_distance: float = 200.0

var is_open: bool = false


## Shows the items as pickups in a row centered at `center` + offset.
func offer(items: Array[ItemData], center: Vector2) -> void:
	clear()
	if items.is_empty():
		return
	is_open = true
	var points: Array[Vector2] = get_row(items.size(), center)
	for i: int in items.size():
		var pickup: ItemPickup = PICKUP_SCENE.instantiate()
		pickup.item = items[i]
		pickup.position = to_local(points[i])
		pickup.collected.connect(_on_collected)
		add_child(pickup)


## Global positions of a row of `count` pickups for a ship at `center`: the
## first placement (offset, the opposite side, toward the middle of the bounds,
## sideways) that keeps every pickup min_distance away; else the farthest one.
func get_row(count: int, center: Vector2) -> Array[Vector2]:
	var reach: float = maxf(offset.length(), min_distance + 60.0)
	var directions: Array[Vector2] = [offset.normalized(), -offset.normalized()]
	if bounds.has_area() and bounds.get_center().distance_to(center) > 1.0:
		directions.append(center.direction_to(bounds.get_center()))
	directions.append_array([Vector2.LEFT, Vector2.RIGHT])
	var best: Array[Vector2] = []
	var best_gap: float = -1.0
	for direction: Vector2 in directions:
		var vertical: bool = absf(direction.y) >= absf(direction.x)
		var step: Vector2 = Vector2(spacing, 0.0) if vertical else Vector2(0.0, spacing)
		var middle: Vector2 = center + (offset if direction == offset.normalized() else direction * reach)
		var row: Array[Vector2] = []
		var gap: float = INF
		for i: int in count:
			var point: Vector2 = _clamp_to_bounds(middle + step * (float(i) - float(count - 1) * 0.5))
			row.append(point)
			gap = minf(gap, point.distance_to(center))
		if gap >= min_distance:
			return row
		if gap > best_gap:
			best = row
			best_gap = gap
	return best


func get_pickups() -> Array[ItemPickup]:
	var pickups: Array[ItemPickup] = []
	for child: Node in get_children():
		var pickup: ItemPickup = child as ItemPickup
		if pickup != null and not pickup.is_queued_for_deletion() and not pickup.is_leaving():
			pickups.append(pickup)
	return pickups


## Removes every pickup without choosing (they switch off and vanish).
func clear() -> void:
	is_open = false
	for pickup: ItemPickup in get_pickups():
		pickup.dismiss()


func _on_collected(pickup: ItemPickup) -> void:
	if not is_open:
		return
	var item: ItemData = pickup.item
	clear()
	item_chosen.emit(item)


func _clamp_to_bounds(point: Vector2) -> Vector2:
	if not bounds.has_area():
		return point
	return point.clamp(bounds.position, bounds.end)
