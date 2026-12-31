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
## free_point: air left next to the rock, and directions tried around it.
const FREE_MARGIN: float = 8.0
const FREE_ANGLES: int = 16
## Corners of the drawn outline.
const OUTLINE_POINTS: int = 11

var _centers: PackedVector2Array = PackedVector2Array()
var _radii: PackedFloat32Array = PackedFloat32Array()
## Outline of every rock, in local coordinates.
var _outlines: Array[PackedVector2Array] = []
var _shapes: Array[CollisionShape2D] = []

## Fields in the tree, so enemies can find rocks without a reference (drills,
## wallbreakers). Usually zero or one.
static var active_fields: Array[AsteroidField] = []


func _enter_tree() -> void:
	active_fields.append(self)


func _exit_tree() -> void:
	active_fields.erase(self)


## True if a circle at the global `point` touches any rock of any field.
static func touches_any(point: Vector2, radius: float) -> bool:
	for field: AsteroidField in active_fields:
		if field.find_rock(point, radius) >= 0:
			return true
	return false


## `point` if a circle there touches no rock; else the closest free spot next to
## the rock, inside `bounds` (no area = anywhere). For enemies that never move:
## inside a rock no bullet could reach them and the floor would not end.
static func free_point(point: Vector2, radius: float, bounds: Rect2) -> Vector2:
	for field: AsteroidField in active_fields:
		var index: int = field.find_rock(point, radius)
		if index < 0:
			continue
		var center: Vector2 = field.to_global(field._centers[index])
		var reach: float = field._radii[index] + radius + FREE_MARGIN
		var away: float = center.angle_to_point(point)
		for i: int in FREE_ANGLES:
			# 0, +1, -1, +2, -2...: the side it was already on comes first.
			var step: int = ceili(i / 2.0) * (1 if i % 2 == 1 else -1)
			var spot: Vector2 = center + Vector2.from_angle(away + TAU * step / FREE_ANGLES) * reach
			if (not bounds.has_area() or bounds.has_point(spot)) and not touches_any(spot, radius):
				return spot
	return point


## Breaks every rock of every field that a circle at the global `point`
## touches. Returns how many broke.
static func break_any(point: Vector2, radius: float) -> int:
	var broken: int = 0
	for field: AsteroidField in active_fields:
		var index: int = field.find_rock(point, radius)
		while index >= 0:
			field.break_rock(index)
			broken += 1
			index = field.find_rock(point, radius)
	return broken


## The rock whose edge is closest to the global `point`, within `reach`: x, y and radius (z = 0: none).
static func nearest_rock(point: Vector2, reach: float) -> Vector3:
	var best := Vector3.ZERO
	var best_distance: float = reach
	for rock: Vector3 in rocks_near(point, reach):
		var distance: float = point.distance_to(Vector2(rock.x, rock.y)) - rock.z
		if distance <= best_distance:
			best = rock
			best_distance = distance
	return best


## Rocks within `reach` of the global `point`: x, y (global) and radius.
static func rocks_near(point: Vector2, reach: float) -> Array[Vector3]:
	var rocks: Array[Vector3] = []
	for field: AsteroidField in active_fields:
		for i: int in field._centers.size():
			var center: Vector2 = field.to_global(field._centers[i])
			if center.distance_to(point) - field._radii[i] <= reach:
				rocks.append(Vector3(center.x, center.y, field._radii[i]))
	return rocks


func _ready() -> void:
	material = PixelRock.material(edge_color)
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


## One more rock at the global `point` (haulers and heralds). Over `most`, the oldest one crumbles.
func add_rock(point: Vector2, radius: float, rng: RandomNumberGenerator, most: int) -> void:
	if _centers.size() >= most:
		break_rock(0)
	_add_rock(to_local(point), radius, rng)
	queue_redraw()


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


## Index of a rock that a circle at the global `point` touches, or -1.
func find_rock(point: Vector2, radius: float) -> int:
	var local: Vector2 = to_local(point)
	for i: int in _centers.size():
		var reach: float = _radii[i] + radius
		if local.distance_squared_to(_centers[i]) <= reach * reach:
			return i
	return -1


## Removes rock `index` with a burst of debris (drills).
func break_rock(index: int) -> void:
	var center: Vector2 = to_global(_centers[index])
	NeonFx.explosion(center, edge_color, _radii[index] * 0.5)
	Sfx.play_at(&"meteor_crack", center)
	_shapes[index].queue_free()
	_shapes.remove_at(index)
	_centers.remove_at(index)
	_radii.remove_at(index)
	_outlines.remove_at(index)
	queue_redraw()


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
	# Pixel art rocks (PixelRock shader).
	for i: int in _outlines.size():
		PixelRock.draw_rock(self, _outlines[i], _centers[i], _radii[i])
