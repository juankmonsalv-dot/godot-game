class_name Arena
extends Node2D
## Square play area centered on the node. Its walls are a ForceField that
## only shows near the ship (Juan, 2026-12-15); the old NeonGrid border is
## kept but hidden (ripples from explosions still go to it). It also builds
## invisible walls on the "world" layer (5) so the ship cannot leave it.
## Enemies are Area2D and fly over the walls, so they can spawn outside.
## Events can resize it (set_size), move it (set_center) or switch it off
## for a while (set_active(false), the chase); bounds_changed tells the run.

## The play area moved, grew or shrank (global coordinates).
signal bounds_changed(bounds: Rect2)

@export var size: Vector2 = Vector2(2400.0, 2400.0)
@export var grid_step: float = 80.0
@export var wall_thickness: float = 64.0

const WORLD_LAYER: int = 1 << 4

## Four walls: top, bottom, left, right.
var _walls: Array[StaticBody2D] = []
var _is_active: bool = true
var _grid := NeonGrid.new()
var _field := ForceField.new()


func _ready() -> void:
	for i: int in 4:
		var body := StaticBody2D.new()
		body.collision_layer = WORLD_LAYER
		body.collision_mask = 0
		var collision := CollisionShape2D.new()
		collision.shape = RectangleShape2D.new()
		body.add_child(collision)
		add_child(body)
		_walls.append(body)
	_grid.show_lines = false  # pixel art: the stage backdrop is the floor, no grid
	_grid.visible = false  # the force field is the border now
	add_child(_grid)
	add_child(_field)
	_layout_walls()


## Play area in global coordinates.
func get_bounds() -> Rect2:
	return Rect2(global_position - size * 0.5, size)


## Grows or shrinks the play area around its center.
func set_size(new_size: Vector2) -> void:
	size = new_size
	_layout_walls()
	bounds_changed.emit(get_bounds())


## Moves the play area so it is centered on `center` (snapped to the grid,
## so the floor lines do not jump).
func set_center(center: Vector2) -> void:
	global_position = (center / grid_step).round() * grid_step
	bounds_changed.emit(get_bounds())


## Inactive = no walls and no grid (the chase draws its own endless floor).
func set_active(active: bool) -> void:
	_is_active = active
	visible = active
	for wall: StaticBody2D in _walls:
		wall.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		(wall.get_child(0) as CollisionShape2D).set_deferred(&"disabled", not active)


func is_active() -> bool:
	return _is_active


func _layout_walls() -> void:
	if _walls.is_empty():
		return
	var half: Vector2 = size * 0.5
	_grid.set_area(Rect2(-half, size), grid_step)
	_field.size = size
	var t: float = wall_thickness
	_set_wall(_walls[0], Vector2(0.0, -half.y - t * 0.5), Vector2(size.x + t * 2.0, t))
	_set_wall(_walls[1], Vector2(0.0, half.y + t * 0.5), Vector2(size.x + t * 2.0, t))
	_set_wall(_walls[2], Vector2(-half.x - t * 0.5, 0.0), Vector2(t, size.y))
	_set_wall(_walls[3], Vector2(half.x + t * 0.5, 0.0), Vector2(t, size.y))


func _set_wall(body: StaticBody2D, center: Vector2, wall_size: Vector2) -> void:
	body.position = center
	((body.get_child(0) as CollisionShape2D).shape as RectangleShape2D).size = wall_size
