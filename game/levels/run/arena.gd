class_name Arena
extends Node2D
## Square play area centered on (0, 0): draws a neon grid and builds
## invisible walls on the "world" layer (5) so the ship cannot leave it.
## Enemies are Area2D and fly over the walls, so they can spawn outside.

@export var size: Vector2 = Vector2(2400.0, 2400.0)
@export var grid_step: float = 80.0
@export var wall_thickness: float = 64.0
@export var grid_color: Color = Color(0.25, 0.4, 0.9, 0.25)
@export var border_color: Color = Color(0.35, 0.85, 1.0, 0.9)

const WORLD_LAYER: int = 1 << 4


func _ready() -> void:
	var half: Vector2 = size * 0.5
	var t: float = wall_thickness
	_add_wall(Vector2(0.0, -half.y - t * 0.5), Vector2(size.x + t * 2.0, t))
	_add_wall(Vector2(0.0, half.y + t * 0.5), Vector2(size.x + t * 2.0, t))
	_add_wall(Vector2(-half.x - t * 0.5, 0.0), Vector2(t, size.y))
	_add_wall(Vector2(half.x + t * 0.5, 0.0), Vector2(t, size.y))


## Play area in global coordinates.
func get_bounds() -> Rect2:
	return Rect2(global_position - size * 0.5, size)


func _draw() -> void:
	var half: Vector2 = size * 0.5
	var x: float = -half.x
	while x <= half.x:
		draw_line(Vector2(x, -half.y), Vector2(x, half.y), grid_color, 2.0)
		x += grid_step
	var y: float = -half.y
	while y <= half.y:
		draw_line(Vector2(-half.x, y), Vector2(half.x, y), grid_color, 2.0)
		y += grid_step
	draw_rect(Rect2(-half, size), border_color, false, 4.0)


func _add_wall(center: Vector2, wall_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	body.position = center
	var shape := RectangleShape2D.new()
	shape.size = wall_size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
