class_name BulletArea
extends RefCounted
## Enemies touching a circle or a segment, for bullet behaviours that act on
## an area. Neutral ships (the merchant) are left out.

const ENEMY_MASK: int = 1 << 1

static var _query: PhysicsShapeQueryParameters2D
static var _circle := CircleShape2D.new()
static var _rect := RectangleShape2D.new()


static func in_circle(from: Node2D, center: Vector2, radius: float, limit: int = 32) -> Array[Node2D]:
	_circle.radius = radius
	return _find(from, _circle, Transform2D(0.0, center), limit)


static func in_rect(from: Node2D, area: Rect2, limit: int = 64) -> Array[Node2D]:
	_rect.size = area.size.max(Vector2.ONE)
	return _find(from, _rect, Transform2D(0.0, area.get_center()), limit)


static func on_segment(from: Node2D, a: Vector2, b: Vector2, width: float, limit: int = 16) -> Array[Node2D]:
	_rect.size = Vector2(maxf(1.0, a.distance_to(b)), width)
	return _find(from, _rect, Transform2D((b - a).angle(), (a + b) * 0.5), limit)


static func _find(from: Node2D, shape: Shape2D, at: Transform2D, limit: int) -> Array[Node2D]:
	if _query == null:
		_query = PhysicsShapeQueryParameters2D.new()
		_query.collision_mask = ENEMY_MASK
		_query.collide_with_areas = true
		_query.collide_with_bodies = true
	_query.shape = shape
	_query.transform = at
	var found: Array[Node2D] = []
	for hit: Dictionary in from.get_world_2d().direct_space_state.intersect_shape(_query, limit):
		var target: Node2D = hit["collider"] as Node2D
		if target != null and target.has_method(&"take_damage") and not target.is_in_group(&"neutral"):
			found.append(target)
	return found
