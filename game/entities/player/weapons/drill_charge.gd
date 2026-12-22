class_name DrillCharge
extends Node2D
## The Taladro's charge while it lasts (DrillChargeAbility): child of the
## Player, frees itself at the end.

const HIT_RADIUS: float = 34.0
## Centre of the hit circle, ahead of the ship.
const REACH: float = 16.0
const MAX_HITS: int = 16
const COLOR: Color = Color(1.0, 0.88, 0.3)

var controller: ShipAbilityController
var ability: DrillChargeAbility

var _player: Player
var _direction: Vector2 = Vector2.RIGHT
var _left: float = 0.0
var _hit: Dictionary = {}
var _trail: PackedVector2Array = PackedVector2Array()
var _query := PhysicsShapeQueryParameters2D.new()


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null or ability == null:
		queue_free()
		return
	top_level = true
	z_index = -1
	_direction = Vector2.from_angle(_player.global_rotation)
	_left = ability.charge_seconds
	_player.damage_filters.push_front(_block)
	_player.velocity = _direction * ability.charge_speed
	var circle := CircleShape2D.new()
	circle.radius = HIT_RADIUS
	_query.shape = circle
	_query.collision_mask = OrbitDrones.ENEMY_MASK
	_query.collide_with_areas = true
	_query.collide_with_bodies = true


func _exit_tree() -> void:
	if _player != null:
		_player.damage_filters.erase(_block)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or _player.is_dead:
		_player.velocity = _direction * _player.move_speed
		queue_free()
		return
	_player.velocity = _direction * ability.charge_speed
	var front: Vector2 = _player.global_position + _direction * REACH
	# A bit further ahead than the hit, so the ship never bumps into the rock.
	AsteroidField.break_any(front + _direction * REACH, HIT_RADIUS)
	_drill(front)
	_trail.append(_player.global_position)
	queue_redraw()


func _drill(front: Vector2) -> void:
	_query.transform = Transform2D(0.0, front)
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(_query, MAX_HITS):
		var target: Node2D = hit["collider"] as Node2D
		if target == null or _hit.has(target.get_instance_id()) or not target.has_method(&"take_damage") \
				or target.is_in_group(&"neutral"):
			continue
		_hit[target.get_instance_id()] = true
		target.call(&"take_damage", float(ability.damage))
		if target is Enemy and not (target as Enemy).is_active and is_instance_valid(controller):
			controller.reduce_cooldown(ability.refund_seconds)


## Nothing hurts the ship behind its drills.
func _block(_amount: int) -> int:
	return 0


func _draw() -> void:
	if _trail.size() < 2:
		return
	var side: Vector2 = _direction.orthogonal() * 11.0
	for i: int in range(1, _trail.size()):
		var strength: float = float(i) / _trail.size()
		for offset: Vector2 in [side, -side]:
			draw_line(_trail[i - 1] + offset - global_position, _trail[i] + offset - global_position,
					Color(COLOR, strength * 0.7), 2.0 + 6.0 * strength)
