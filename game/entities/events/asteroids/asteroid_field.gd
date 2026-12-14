class_name AsteroidField
extends StaticBody2D
## Fixed rocks that block every bullet (the ship's and the enemies') and the
## ship itself: cover for both sides. They sit on the "world" layer (5), like
## the arena walls, so bullets, the laser and bounces already treat them as
## walls. One body with one circle shape per rock, drawn by this one node:
## no node per rock. Enemies are Area2D and fly over them, like over walls.

@export var min_radius: float = 40.0
@export var max_radius: float = 110.0
## Empty space kept between rocks.
@export var gap: float = 90.0
@export var fill_color: Color = Color(0.09, 0.08, 0.14, 1.0)
@export var edge_color: Color = Color(0.75, 0.55, 1.0, 0.85)

const WORLD_LAYER: int = 1 << 4
const PLACE_ATTEMPTS: int = 30
## Corners of the drawn outline.
const OUTLINE_POINTS: int = 11

var _centers: PackedVector2Array = PackedVector2Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
## Outline of every rock, in local coordinates.
var _outlines: Array[PackedVector2Array] = []
var _shapes: Array[CollisionShape2D] = []


func _ready() -> void:
	collision_layer = WORLD_LAYER
	collision_mask = 0
	z_index = -1


## Scatters `count` rocks inside `bounds` (global coordinates), none within
## `clear_radius` of `clear_center` (where the ship is). Replaces any field.
## Returns how many fitted.
func generate(bounds: Rect2, count: int, rng: RandomNumberGenerator,
		clear_center: Vector2, clear_radius: float) -> int:
	clear()
	var local_bounds := Rect2(to_local(bounds.position), bounds.size)
	var local_clear: Vector2 = to_local(clear_center)
	for i: int in count:
		for attempt: int in PLACE_ATTEMPTS:
			var radius: float = rng.randf_range(min_radius, max_radius)
			var inner: Rect2 = local_bounds.grow(-radius)
			if not inner.has_area():
				break
			var center := Vector2(rng.randf_range(inner.position.x, inner.end.x),
					rng.randf_range(inner.position.y, inner.end.y))
			if _fits(center, radius, local_clear, clear_radius):
				_add_rock(center, radius, rng)
				break
	queue_redraw()
	return _centers.size()


## Removes every rock.
func clear() -> void:
	for shape: CollisionShape2D in _shapes:
		shape.queue_free()
	_shapes.clear()
	_centers.clear()
	_radii.clear()
	_outlines.clear()
	queue_redraw()


func get_count() -> int:
	return _centers.size()


## True if the global point is inside a rock (tests, spawn checks).
func is_blocked(point: Vector2) -> bool:
	var local: Vector2 = to_local(point)
	for i: int in _centers.size():
		if local.distance_squared_to(_centers[i]) <= _radii[i] * _radii[i]:
			return true
	return false


func _fits(center: Vector2, radius: float, clear_center: Vector2, clear_radius: float) -> bool:
	if center.distance_to(clear_center) < radius + clear_radius:
		return false
	for i: int in _centers.size():
		if center.distance_to(_centers[i]) < radius + _radii[i] + gap:
			return false
	return true


func _add_rock(center: Vector2, radius: float, rng: RandomNumberGenerator) -> void:
	_centers.append(center)
	_radii.append(radius)
	# Lumpy outline that never dips far inside the hit circle, so what you
	# see is what blocks.
	var outline := PackedVector2Array()
	var start: float = rng.randf() * TAU
	for p: int in OUTLINE_POINTS:
		var angle: float = start + TAU * float(p) / float(OUTLINE_POINTS)
		outline.append(center + Vector2.from_angle(angle) * radius * rng.randf_range(0.92, 1.12))
	_outlines.append(outline)
	var circle := CircleShape2D.new()
	circle.radius = radius
	var shape := CollisionShape2D.new()
	shape.shape = circle
	shape.position = center
	add_child(shape)
	_shapes.append(shape)


func _draw() -> void:
	for outline: PackedVector2Array in _outlines:
		draw_colored_polygon(outline, fill_color)
		var closed: PackedVector2Array = outline.duplicate()
		closed.append(outline[0])
		draw_polyline(closed, edge_color, 3.0)
