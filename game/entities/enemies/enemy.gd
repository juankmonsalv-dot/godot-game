class_name Enemy
extends Area2D
## Generic pooled enemy. Its look and behavior come from an EnemyData resource.
## Collision: layer 2 (enemies), mask 1 (player).
## While pooled (inactive) its shape is disabled, so bullets and the player
## never touch an invisible enemy.

## Emitted once when the enemy leaves play. The spawner returns it to the pool.
signal died(enemy: Enemy, killed_by_player: bool)

const BLOB_POINTS: int = 10
const MIN_MOVE_SQUARED: float = 0.0001

var data: EnemyData
var health: int = 0
var is_active: bool = false
## RANGED enemies stay inside this rect (global coordinates) so they never
## hide behind the arena walls. Empty = no limit.
var move_bounds: Rect2 = Rect2()

var _target: Node2D
var _projectiles: EnemyProjectilePool
var _age: float = 0.0
var _orbit_angle: float = 0.0
var _orbit_radius: float = 0.0
var _strafe_sign: float = 1.0
var _fire_cooldown: float = 0.0
var _is_charging: bool = false
var _shape: CircleShape2D = CircleShape2D.new()
var _polygon: PackedVector2Array = PackedVector2Array()

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_collision.shape = _shape
	body_entered.connect(_on_contact)
	if not is_active:
		_set_active(false)


## Called by the spawner when taking the enemy out of the pool.
## `projectiles` is where RANGED enemies fire; without it they never shoot.
func activate(enemy_data: EnemyData, target: Node2D, spawn_position: Vector2, projectiles: EnemyProjectilePool = null) -> void:
	if data != enemy_data:
		data = enemy_data
		_shape.radius = data.radius
		_build_polygon()
	health = data.max_health
	_target = target
	_projectiles = projectiles
	global_position = spawn_position
	_age = randf() * 10.0  # Desyncs the weave of a squad.
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	# First shot after a random part of the interval (plus the windup), so a
	# squad of turrets does not fire in unison.
	_fire_cooldown = data.fire_windup + randf_range(0.5, 1.0) * data.fire_interval
	_is_charging = false
	if is_instance_valid(target):
		var offset: Vector2 = spawn_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = offset.length()
		rotation = (-offset).angle()
	queue_redraw()
	_set_active(true)


func take_damage(amount: int) -> void:
	if not is_active:
		return
	health -= amount
	if health <= 0:
		_die(true)


## Removes the enemy silently (no died signal). Used when a wave is aborted.
func despawn() -> void:
	_set_active(false)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	_age += delta
	match data.behavior:
		EnemyData.Behavior.CHASE:
			_chase(delta)
		EnemyData.Behavior.ORBIT:
			_orbit(delta)
		EnemyData.Behavior.RANGED:
			_hold_range(delta)
			_update_fire(delta)


func _chase(delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(_target.global_position)
	var velocity: Vector2 = direction * data.speed
	if data.weave_amplitude > 0.0:
		# Derivative of a sine sway: moves `weave_amplitude` px to each side.
		var omega: float = TAU * data.weave_frequency
		velocity += direction.orthogonal() * cos(_age * omega) * data.weave_amplitude * omega
	_move(velocity * delta)


func _orbit(delta: float) -> void:
	_orbit_radius = maxf(_orbit_radius - data.orbit_close_in_speed * delta, 0.0)
	_orbit_angle += data.orbit_angular_speed * delta
	var desired: Vector2 = _target.global_position + Vector2.from_angle(_orbit_angle) * _orbit_radius
	_move(global_position.move_toward(desired, data.speed * delta) - global_position)


## RANGED: approach when too far, back off when too close, always strafe.
func _hold_range(delta: float) -> void:
	var to_target: Vector2 = _target.global_position - global_position
	var distance: float = to_target.length()
	var direction: Vector2 = to_target / distance if distance > 0.0 else Vector2.RIGHT
	var radial: float = 0.0
	if distance > data.preferred_distance + data.distance_tolerance:
		radial = 1.0
	elif distance < data.preferred_distance - data.distance_tolerance:
		radial = -1.0
	var velocity: Vector2 = direction * radial * data.speed
	velocity += direction.orthogonal() * _strafe_sign * data.strafe_speed
	var desired: Vector2 = global_position + velocity * delta
	if move_bounds.has_area():
		var clamped: Vector2 = desired.clamp(move_bounds.position, move_bounds.end)
		if not clamped.is_equal_approx(desired):
			_strafe_sign = -_strafe_sign  # Hit the edge: slide the other way.
		desired = clamped
	global_position = desired
	rotation = direction.angle()  # Always faces (aims at) the target.


func _update_fire(delta: float) -> void:
	if _projectiles == null:
		return
	var in_range: bool = global_position.distance_squared_to(_target.global_position) <= data.fire_range * data.fire_range
	if not in_range:
		# Out of range: wait, and show the full windup again once back in range.
		_fire_cooldown = maxf(_fire_cooldown, data.fire_windup)
		_set_charging(false)
		return
	_fire_cooldown -= delta
	_set_charging(_fire_cooldown <= data.fire_windup)
	if _fire_cooldown <= 0.0:
		_fire()
		_fire_cooldown += data.fire_interval
		_set_charging(false)


func _fire() -> void:
	var aim: Vector2 = global_position.direction_to(_target.global_position)
	var muzzle: Vector2 = global_position + aim * data.radius
	var spread: float = deg_to_rad(data.burst_spread_degrees)
	var count: int = data.burst_count
	for i: int in count:
		var t: float = 0.0 if count == 1 else float(i) / float(count - 1) - 0.5
		_projectiles.fire(muzzle, aim.rotated(t * spread), data.projectile_speed,
				data.projectile_damage, data.projectile_lifetime, data.projectile_color)


func _move(motion: Vector2) -> void:
	global_position += motion
	if motion.length_squared() > MIN_MOVE_SQUARED:
		rotation = motion.angle()


func _set_charging(value: bool) -> void:
	if _is_charging != value:
		_is_charging = value
		queue_redraw()


func _draw() -> void:
	if data == null:
		return
	draw_colored_polygon(_polygon, data.color)
	if data.look == EnemyData.Look.TURRET:
		var r: float = data.radius
		draw_rect(Rect2(Vector2(0.0, -r * 0.18), Vector2(r * 1.4, r * 0.36)), data.color)
		draw_circle(Vector2.ZERO, r * 0.35, Color.WHITE if _is_charging else data.color.darkened(0.5))
		if _is_charging:
			draw_arc(Vector2.ZERO, r * 1.35, 0.0, TAU, 24, data.projectile_color, 2.0)


func _build_polygon() -> void:
	# Placeholder art sized to the radius, facing right (forward).
	var r: float = data.radius
	match data.look:
		EnemyData.Look.DIAMOND:
			_polygon = PackedVector2Array([Vector2(r, 0), Vector2(0, r), Vector2(-r, 0), Vector2(0, -r)])
		EnemyData.Look.BLOB:
			_polygon = PackedVector2Array()
			for i: int in BLOB_POINTS:
				var angle: float = TAU * float(i) / float(BLOB_POINTS)
				_polygon.append(Vector2(cos(angle) * r * 1.2, sin(angle) * r * 0.8))
		EnemyData.Look.TURRET:
			_polygon = PackedVector2Array()
			for i: int in 6:
				_polygon.append(Vector2.from_angle(TAU * float(i) / 6.0) * r)
		_:
			_polygon = PackedVector2Array([Vector2(r, 0), Vector2(-r * 0.8, r * 0.8), Vector2(-r * 0.8, -r * 0.8)])


func _on_contact(other: Node2D) -> void:
	if not is_active:
		return
	if other.has_method(&"take_damage"):
		other.call(&"take_damage", data.contact_damage)
	_die(false)


func _die(killed_by_player: bool) -> void:
	_set_active(false)
	died.emit(self, killed_by_player)


func _set_active(value: bool) -> void:
	is_active = value
	visible = value
	set_physics_process(value)
	# Deferred: shapes cannot change during a physics callback.
	_collision.set_deferred(&"disabled", not value)
