class_name Meteor
extends Area2D
## One rock of a meteor shower. Pooled by MeteorShower: activate() / despawn().
## On the enemy layer (2) so every player weapon hits it; it only watches the
## ship (mask 1), so 200 enemies cost it nothing. Ramming the ship deals
## `contact_damage`; small rocks break on impact, big ones keep going.
## Shot to zero health it asks the shower to split it (signal shattered).

signal shattered(meteor: Meteor)
signal left_play(meteor: Meteor)

const SIZE_RADIUS: PackedFloat32Array = [16.0, 30.0, 52.0]
const SIZE_HEALTH: PackedInt32Array = [30, 120, 300]
const PATH_PREVIEW: float = 520.0
const COLOR_EDGE := Color(1.0, 0.6, 0.25)

var size_class: int = 0
var health: int = 1
## Fraction of decimal damage not removed yet (see _whole_damage).
var _damage_carry: float = 0.0
var velocity: Vector2 = Vector2.ZERO
var radius: float = 16.0
var is_active: bool = false
var contact_damage: int = Balance.HULL_UNIT
## Rocks die when they leave this rect (play area grown by a margin).
var bounds: Rect2 = Rect2()

var _spin: float = 0.0
var _angle: float = 0.0
var _shape := CircleShape2D.new()
var _collision := CollisionShape2D.new()
var _polygon: PackedVector2Array = PackedVector2Array()
var _rock := Node2D.new()
var _rock_material: ShaderMaterial = PixelRock.material(COLOR_EDGE)


func _ready() -> void:
	collision_layer = 1 << 1
	collision_mask = 1
	monitorable = true
	_collision.shape = _shape
	add_child(_collision)
	_rock.material = _rock_material
	_rock.draw.connect(_draw_rock)
	add_child(_rock)
	body_entered.connect(_on_body_entered)
	if not is_active:
		_set_active(false)


func activate(new_size: int, start: Vector2, new_velocity: Vector2, rng: RandomNumberGenerator) -> void:
	size_class = clampi(new_size, 0, 2)
	radius = SIZE_RADIUS[size_class]
	health = SIZE_HEALTH[size_class]
	_damage_carry = 0.0
	_shape.radius = radius
	velocity = new_velocity
	global_position = start
	_spin = rng.randf_range(-2.0, 2.0)
	_angle = rng.randf() * TAU
	_build_polygon(rng)
	_set_active(true)
	queue_redraw()


func despawn() -> void:
	_set_active(false)


func take_damage(raw_amount: float) -> void:
	if not is_active or raw_amount <= 0.0:
		return
	health -= _whole_damage(raw_amount)
	if health <= 0:
		_set_active(false)
		shattered.emit(self)


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	_angle += _spin * delta
	if not bounds.grow(radius).has_point(global_position):
		# Entered from outside: only leaves once it is moving away.
		var center: Vector2 = bounds.get_center()
		if velocity.dot(global_position - center) > 0.0:
			_set_active(false)
			left_play.emit(self)
			return
	queue_redraw()


func _draw() -> void:
	# Path ahead, so rocks coming from off screen can be read in time.
	var ahead: Vector2 = velocity.normalized() * PATH_PREVIEW
	draw_dashed_line(Vector2.ZERO, ahead, Color(1.0, 0.55, 0.2, 0.18), 2.0 + float(size_class), 14.0)
	# The rock itself: a child with the pixel rock shader, turned by _angle (light kept top-left).
	_rock.rotation = _angle
	_rock_material.set_shader_parameter(&"light_angle", -_angle)
	_rock.queue_redraw()


func _draw_rock() -> void:
	PixelRock.draw_rock(_rock, _polygon, Vector2.ZERO, radius)


func _build_polygon(rng: RandomNumberGenerator) -> void:
	var sides: int = 7 + size_class * 2
	_polygon.resize(sides)
	for i: int in sides:
		var r: float = radius * rng.randf_range(0.78, 1.05)
		_polygon[i] = Vector2.from_angle(TAU * float(i) / float(sides)) * r


func _on_body_entered(body: Node2D) -> void:
	if not is_active:
		return
	if body.has_method(&"take_damage"):
		HitSource.mark(HitSource.METEOR)
		body.call(&"take_damage", contact_damage)
	if size_class == 0:
		_set_active(false)
		left_play.emit(self)


func _set_active(value: bool) -> void:
	is_active = value
	visible = value
	set_physics_process(value)
	_collision.set_deferred(&"disabled", not value)


## Player damage can be decimal (1.25): health stays whole and the fraction
## carries over to the next hit, so 4 hits of 1.25 remove exactly 5.
func _whole_damage(raw_amount: float) -> int:
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	return whole
