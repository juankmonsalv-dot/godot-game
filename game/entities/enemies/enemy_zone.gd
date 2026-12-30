class_name EnemyZone
extends StaticBody2D
## Something an enemy leaves on the arena for a few seconds: a cloud that slows the ship, a
## circle that burns it, or a wall of light that stops ships and bullets of both sides.
## It warns first (only an outline) and then works for `seconds`. Created by EnemyRequests as a
## child of the spawner; gone when the wave ends or, with `owner_enemy`, when that enemy dies.

enum Kind { CLOUD, BURN, WALL }

const WORLD_LAYER: int = 1 << 4
const WALL_THICKNESS: float = 14.0
const FADE_TIME: float = 0.4
const BURN_INTERVAL: float = 0.6

var kind: Kind = Kind.CLOUD
var radius: float = 60.0
## Length of a wall.
var length: float = 400.0
var warn_left: float = 0.0
var seconds: float = 4.0
var slow_factor: float = 0.5
var damage: int = Balance.HULL_UNIT
var color: Color = Color.WHITE
var target: Node2D
var owner_enemy: Enemy
## Who made it (HitSource id).
var source_id: StringName = &""
var _owner_life: int = 0
var _warn_time: float = 0.0
var _age: float = 0.0
var _burn_wait: float = 0.0
## Draws the wall (WALL only).
var _wall: LightWall


## Takes radius, times and strength from the enemy that makes it.
func setup(source: Enemy, zone_kind: Kind, zone_target: Node2D) -> void:
	var data: EnemyData = source.data
	kind = zone_kind
	source_id = data.id
	target = zone_target
	color = source.accent_color
	if kind == Kind.CLOUD:
		radius = data.cloud_radius
		seconds = data.cloud_seconds
		slow_factor = data.cloud_slow
	else:
		radius = data.zone_radius
		length = data.zone_radius * 2.0
		seconds = data.zone_seconds
		warn_left = data.zone_warn
		damage = source.get_scaled_damage(data.projectile_damage)
		owner_enemy = source
		_owner_life = source.life_id
	_warn_time = warn_left


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	z_index = -1
	if kind == Kind.WALL:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(length, WALL_THICKNESS)
		var collision := CollisionShape2D.new()
		collision.shape = shape
		add_child(collision)
		_wall = LightWall.new()
		_wall.length = length
		_wall.color = color
		add_child(_wall)


func is_working() -> bool:
	return warn_left <= 0.0 and seconds > 0.0


## Player bullets and lasers call this on the walls they hit.
func take_bullet(at: Vector2, _amount: float) -> void:
	if _wall != null:
		_wall.ripple(to_local(at).x)


func _physics_process(delta: float) -> void:
	_age += delta
	if _wall == null:
		queue_redraw()
	else:
		_wall.warned = _get_warned()
		_wall.fade = clampf(seconds / FADE_TIME, 0.0, 1.0)
	if owner_enemy != null and (not owner_enemy.is_active or owner_enemy.life_id != _owner_life):
		owner_enemy = null
		seconds = minf(seconds, FADE_TIME) if warn_left <= 0.0 else 0.0
	if warn_left > 0.0 and seconds > 0.0:
		warn_left -= delta
		if warn_left <= 0.0 and kind == Kind.WALL:
			collision_layer = WORLD_LAYER
		return
	seconds -= delta
	if seconds <= 0.0:
		queue_free()
		return
	if kind == Kind.WALL or not is_instance_valid(target):
		return
	_burn_wait -= delta
	if global_position.distance_to(target.global_position) > radius:
		return
	if kind == Kind.CLOUD:
		if target.has_method(&"apply_slow"):
			target.call(&"apply_slow", slow_factor, 0.15)
	elif _burn_wait <= 0.0 and target.has_method(&"take_damage"):
		_burn_wait = BURN_INTERVAL
		HitSource.mark(source_id)
		target.call(&"take_damage", damage)


## 0..1 through the warning; 1 = it already works.
func _get_warned() -> float:
	return 1.0 - warn_left / _warn_time if _warn_time > 0.0 and warn_left > 0.0 else 1.0


func _draw() -> void:
	var fade: float = clampf(seconds / FADE_TIME, 0.0, 1.0)
	var warned: float = _get_warned()
	match kind:
		Kind.CLOUD:
			var grow: float = minf(_age / FADE_TIME, 1.0) * fade
			for i: int in 7:
				var puff: Vector2 = Vector2.from_angle(TAU * float(i) / 7.0 + _age * 0.25) * radius * 0.5
				draw_circle(puff, radius * (0.42 + 0.06 * sin(_age * 2.0 + float(i))) * grow, Color(color, 0.10))
			draw_circle(Vector2.ZERO, radius * grow, Color(color, 0.12))
			draw_arc(Vector2.ZERO, radius * grow, 0.0, TAU, 44, Color(color, 0.45 * fade), 2.0)
			for i: int in 12:
				var speck: Vector2 = Vector2.from_angle(float(i) * 2.4 - _age * 0.5) * radius * (0.2 + 0.065 * float(i)) * grow
				draw_rect(Rect2(speck - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(color.lightened(0.4), 0.8 * fade))
		Kind.BURN:
			if warn_left > 0.0:
				draw_circle(Vector2.ZERO, radius, Color(color, 0.06 + 0.10 * warned))
				draw_arc(Vector2.ZERO, radius, 0.0, TAU, 44, Color(color, 0.8), 2.0)
				draw_arc(Vector2.ZERO, radius * (1.0 - warned), 0.0, TAU, 36, Color(1.0, 0.88, 0.44, 0.8), 2.0)
				return
			var flicker: float = 0.85 + 0.15 * sin(_age * 18.0)
			draw_circle(Vector2.ZERO, radius, Color(color, 0.30 * fade * flicker))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.8 * fade), 3.0)
			for i: int in 4:
				var arm: Vector2 = Vector2.from_angle(TAU * float(i) / 4.0 + _age * 0.6)
				draw_line(arm * radius * 0.35, arm * radius * 0.85, Color(1.0, 0.88, 0.44, 0.7 * fade), 3.0)
			draw_arc(Vector2.ZERO, radius * 0.35, 0.0, TAU, 24, Color(1.0, 0.88, 0.44, 0.7 * fade), 2.0)
