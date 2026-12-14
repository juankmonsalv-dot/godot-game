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

var is_open: bool = false


## Shows the items as pickups in a row centered at `center` + offset.
func offer(items: Array[ItemData], center: Vector2) -> void:
	clear()
	if items.is_empty():
		return
	is_open = true
	var start: Vector2 = center + offset - Vector2(spacing * (items.size() - 1) * 0.5, 0.0)
	for i: int in items.size():
		var pickup: ItemPickup = PICKUP_SCENE.instantiate()
		pickup.item = items[i]
		pickup.position = to_local(_clamp_to_bounds(start + Vector2(spacing * i, 0.0)))
		pickup.collected.connect(_on_collected)
		add_child(pickup)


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
