class_name OrbitDrones
extends Node2D
## "Misiles en órbita": drones circle the ship and fire homing missiles on
## their own at the nearest enemy in range, whether the ship shoots or not.
## Add it as a child of the Player (ItemData.attachments does it).
## Missiles are player bullets built from the ship's current ProjectileStats
## (so pierce, fragments, bounce and arcs carry over), with their own speed,
## size, homing and a share of the damage.

const ENEMY_MASK: int = 1 << 1
const MAX_CANDIDATES: int = 16
## Wait before looking again when no enemy is in range.
const RETRY_DELAY: float = 0.2
const DRONE_COLOR: Color = Color(0.6, 1.0, 0.5)

@export var drone_count: int = 2
@export var orbit_radius: float = 58.0
## Radians per second.
@export var orbit_speed: float = 2.4
## Missiles per second per drone.
@export var fire_rate: float = 1.0
@export var target_range: float = 520.0
## Missile damage relative to the ship's bullets (minimum 1).
@export var damage_ratio: float = 0.5
@export var missile_speed: float = 620.0
@export var missile_lifetime: float = 1.6
@export var missile_size: float = 0.8
@export var missile_homing: float = 300.0

var _player: Player
var _angle: float = 0.0
var _cooldowns: PackedFloat32Array = PackedFloat32Array()
var _query := PhysicsShapeQueryParameters2D.new()


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null:
		push_error("OrbitDrones: must be a child of the Player")
		return
	# Follows the ship but does not turn with it.
	top_level = true
	_cooldowns.resize(drone_count)
	for i: int in drone_count:
		# Staggered, so the drones do not fire together.
		_cooldowns[i] = (float(i) + 1.0) / (fire_rate * drone_count)
	var circle := CircleShape2D.new()
	circle.radius = target_range
	_query.shape = circle
	_query.collision_mask = ENEMY_MASK
	_query.collide_with_areas = true
	_query.collide_with_bodies = true


func get_drone_position(index: int) -> Vector2:
	return global_position + Vector2.from_angle(_angle + TAU * index / drone_count) * orbit_radius


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	global_position = _player.global_position
	_angle = wrapf(_angle + orbit_speed * delta, 0.0, TAU)
	for i: int in drone_count:
		_cooldowns[i] -= delta
		if _cooldowns[i] > 0.0:
			continue
		var from: Vector2 = get_drone_position(i)
		var target: Node2D = _find_target(from)
		if target == null:
			_cooldowns[i] = RETRY_DELAY
			continue
		_fire(from, (target.global_position - from).normalized())
		_cooldowns[i] = 1.0 / maxf(fire_rate, 0.1)
	queue_redraw()


func _find_target(from: Vector2) -> Node2D:
	_query.transform = Transform2D(0.0, from)
	var best: Node2D = null
	var best_distance: float = INF
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(_query, MAX_CANDIDATES):
		var candidate: Node2D = hit["collider"] as Node2D
		# Neutral ships (the merchant) are only hit on purpose, never picked.
		if candidate == null or not candidate.has_method(&"take_damage") or candidate.is_in_group(&"neutral"):
			continue
		var distance: float = from.distance_squared_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _fire(from: Vector2, direction: Vector2) -> void:
	var stats: ProjectileStats = _player.get_projectile_stats()
	stats.damage = maxf(Balance.MIN_SPLIT_DAMAGE, stats.damage * damage_ratio)
	stats.speed = missile_speed
	stats.lifetime = missile_lifetime
	stats.size = missile_size
	stats.homing_turn_rate = maxf(stats.homing_turn_rate, missile_homing)
	var missile: PlayerProjectile = PlayerProjectile.create()
	missile.setup_with_stats(from, direction, stats)
	missile.modulate = DRONE_COLOR
	var parent: Node = _player.projectile_parent if _player.projectile_parent else get_tree().current_scene
	parent.add_child(missile)
	Sfx.play_at(&"drone_shot", from)


func _draw() -> void:
	var art: PixelShipArt = PropSprites.get_art("item_props", &"orbit_drone")
	for i: int in drone_count:
		var local: Vector2 = get_drone_position(i) - global_position
		art.draw_at(self, local, _player.global_rotation - global_rotation)
