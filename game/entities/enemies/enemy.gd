class_name Enemy
extends Area2D
## Generic pooled enemy. Its look and behavior come from an EnemyData resource.
## Collision: layer 2 (enemies), mask 1 (player).
## While pooled (inactive) its shape is disabled, so bullets and the player
## never touch an invisible enemy.

## Emitted once when the enemy leaves play. The spawner returns it to the pool.
signal died(enemy: Enemy, killed_by_player: bool)

const SHAPE_POINTS: int = 3

var data: EnemyData
var health: int = 0
var is_active: bool = false

var _target: Node2D
var _orbit_angle: float = 0.0
var _orbit_radius: float = 0.0
var _shape: CircleShape2D = CircleShape2D.new()
var _polygon: PackedVector2Array = PackedVector2Array()

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_collision.shape = _shape
	body_entered.connect(_on_contact)
	if not is_active:
		_set_active(false)


## Called by the spawner when taking the enemy out of the pool.
func activate(enemy_data: EnemyData, target: Node2D, spawn_position: Vector2) -> void:
	if data != enemy_data:
		data = enemy_data
		_shape.radius = data.radius
		_build_polygon()
		queue_redraw()
	health = data.max_health
	_target = target
	global_position = spawn_position
	if is_instance_valid(target):
		var offset: Vector2 = spawn_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = offset.length()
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
	var target_pos: Vector2 = _target.global_position
	match data.behavior:
		EnemyData.Behavior.CHASE:
			var to_target: Vector2 = target_pos - global_position
			var direction: Vector2 = to_target.normalized()
			global_position += direction * data.speed * delta
			rotation = direction.angle()
		EnemyData.Behavior.ORBIT:
			_orbit_radius = maxf(_orbit_radius - data.orbit_close_in_speed * delta, 0.0)
			_orbit_angle += data.orbit_angular_speed * delta
			var desired: Vector2 = target_pos + Vector2.from_angle(_orbit_angle) * _orbit_radius
			var previous: Vector2 = global_position
			global_position = global_position.move_toward(desired, data.speed * delta)
			var moved: Vector2 = global_position - previous
			if moved.length_squared() > 0.0001:
				rotation = moved.angle()


func _draw() -> void:
	if data == null:
		return
	draw_colored_polygon(_polygon, data.color)


func _build_polygon() -> void:
	# Placeholder art: a triangle pointing right (forward) sized to the radius.
	var r: float = data.radius
	if data.behavior == EnemyData.Behavior.ORBIT:
		_polygon = PackedVector2Array([Vector2(r, 0), Vector2(0, r), Vector2(-r, 0), Vector2(0, -r)])
	else:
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
