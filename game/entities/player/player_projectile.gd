class_name PlayerProjectile
extends Node2D
## Straight-flying bullet. Every physics frame it ray-casts the segment it is
## about to travel, so fast bullets never pass through small enemies.
## Hits the first enemy (layer 2) or wall (layer 5) on its way.

const HIT_MASK: int = (1 << 1) | (1 << 4)

var _velocity: Vector2 = Vector2.ZERO
var _damage: int = 1
var _lifetime: float = 1.0
var _query: PhysicsRayQueryParameters2D


func setup(start_position: Vector2, direction: Vector2, speed: float, damage: int, lifetime: float) -> void:
	global_position = start_position
	rotation = direction.angle()
	_velocity = direction * speed
	_damage = damage
	_lifetime = lifetime


func _ready() -> void:
	_query = PhysicsRayQueryParameters2D.new()
	_query.collision_mask = HIT_MASK
	_query.collide_with_areas = true
	_query.collide_with_bodies = true
	_query.hit_from_inside = true


func _physics_process(delta: float) -> void:
	var from: Vector2 = global_position
	var to: Vector2 = from + _velocity * delta
	_query.from = from
	_query.to = to
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_query)
	if not hit.is_empty():
		var target: Object = hit["collider"]
		if target != null and target.has_method(&"take_damage"):
			target.call(&"take_damage", _damage)
		queue_free()
		return
	global_position = to
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()
