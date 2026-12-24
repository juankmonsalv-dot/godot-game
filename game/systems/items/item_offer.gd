class_name ItemOffer
extends Node2D
## Offers a choice of items. With use_cards (the run) they show as big cards
## that fill the screen (ItemChoiceScreen) and the player clicks one; the game
## waits paused meanwhile. Without it, a row of pickups appears in the arena
## and the ship flies into one; the others switch off and vanish. Spawned
## pickups are children of this node (leaving ones finish their animation,
## then free themselves).

signal item_chosen(item: ItemData)
## Items put on offer (the codex counts them as seen).
signal offered(items: Array[ItemData])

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

## Cards on screen (true) or pickups in the arena (false).
@export var use_cards: bool = true

var is_open: bool = false

var _screen: ItemChoiceScreen
## The tree was paused by this offer (cards) and is resumed on pick or clear.
var _paused_tree: bool = false
## See replace_next().
var _next_items: Callable = Callable()
var _next_title: String = ""


## The next offer() shows the items `pick` returns (Array[ItemData]) and this
## title instead of its own; if it returns none, the offer stays as it was.
func replace_next(pick: Callable, title: String) -> void:
	_next_items = pick
	_next_title = title


## Shows the items: as cards (use_cards, `title` above them) or as pickups in
## a row centered at `center` + offset.
func offer(items: Array[ItemData], center: Vector2, title: String = "Elige un objeto") -> void:
	clear()
	if _next_items.is_valid():
		var replacement: Array[ItemData] = _next_items.call()
		_next_items = Callable()
		if not replacement.is_empty():
			items = replacement
			title = _next_title
	if items.is_empty():
		return
	offered.emit(items)
	is_open = true
	if use_cards:
		_open_cards(items, title)
		return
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
		if child == _screen:
			continue
		var pickup: ItemPickup = child as ItemPickup
		if pickup != null and not pickup.is_queued_for_deletion() and not pickup.is_leaving():
			pickups.append(pickup)
	return pickups


## Items on offer right now (cards or pickups).
func get_choices() -> Array[ItemData]:
	var items: Array[ItemData] = []
	if _screen != null and _screen.is_open:
		return _screen.get_items()
	for pickup: ItemPickup in get_pickups():
		items.append(pickup.item)
	return items


## Takes choice `index` as if the player picked it (tests, debug).
func choose(index: int) -> void:
	if not is_open:
		return
	if _screen != null and _screen.is_open:
		_screen.choose(index)
		return
	var pickups: Array[ItemPickup] = get_pickups()
	if index >= 0 and index < pickups.size():
		pickups[index].collect()


func get_screen() -> ItemChoiceScreen:
	return _screen


## Removes every choice without picking (pickups switch off and vanish).
func clear() -> void:
	is_open = false
	if _screen != null and _screen.is_open:
		_screen.close()
	_resume_tree()
	for pickup: ItemPickup in get_pickups():
		pickup.dismiss()


func _open_cards(items: Array[ItemData], title: String) -> void:
	if _screen == null:
		_screen = ItemChoiceScreen.new()
		_screen.name = &"ItemChoiceScreen"
		_screen.item_chosen.connect(_on_card_chosen)
		add_child(_screen)
	if is_inside_tree() and not get_tree().paused:
		get_tree().paused = true
		_paused_tree = true
	_screen.open(items, title)


func _on_card_chosen(item: ItemData) -> void:
	if not is_open:
		return
	is_open = false
	_resume_tree()
	item_chosen.emit(item)


func _resume_tree() -> void:
	if _paused_tree and is_inside_tree():
		get_tree().paused = false
	_paused_tree = false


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
