class_name DefenseCore
extends StaticBody2D
## Station that the enemies attack during "Defender el núcleo".
## Collision: layer 1 (same as the ship), so enemy contacts and enemy bullets
## hit it through take_damage(). The ship does not collide with it (its mask
## is only the world) and player bullets ignore it (they look for layer 2).

signal health_changed(health: int, max_health: int)
signal destroyed()

const PLAYER_LAYER: int = 1
const FLASH_TIME: float = 0.15
const COLOR := Color(0.35, 1.0, 0.8)
const DANGER_COLOR := Color(1.0, 0.3, 0.35)

@export var max_health: int = 40
@export var radius: float = 54.0

var health: int = 0
## Fraction of decimal damage not removed yet (see _whole_damage).
var _damage_carry: float = 0.0
var is_destroyed: bool = false

var _time: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	collision_layer = PLAYER_LAYER
	collision_mask = 0
	var shape := CircleShape2D.new()
	shape.radius = radius
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	health = max_health


func take_damage(raw_amount: float) -> void:
	if is_destroyed or raw_amount <= 0.0:
		return
	health = maxi(0, health - _whole_damage(raw_amount))
	_flash = FLASH_TIME
	health_changed.emit(health, max_health)
	if health <= 0:
		is_destroyed = true
		# Deferred: this may run inside a physics callback.
		set_deferred(&"collision_layer", 0)
		destroyed.emit()


func get_health_ratio() -> float:
	return float(health) / float(maxi(1, max_health))


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta)
	queue_redraw()


func _draw() -> void:
	var ratio: float = get_health_ratio()
	var color: Color = DANGER_COLOR.lerp(COLOR, ratio)
	if is_destroyed:
		color = Color(0.4, 0.4, 0.45, 0.6)
	elif _flash > 0.0:
		color = Color.WHITE
	var glow: Color = color
	glow.a = 0.12 + 0.06 * sin(_time * 3.0)
	draw_circle(Vector2.ZERO, radius * 1.6, glow)
	# Hexagon hull and a rotating inner ring.
	var hull := PackedVector2Array()
	for i: int in 7:
		hull.append(Vector2.from_angle(TAU * float(i) / 6.0) * radius)
	draw_polyline(hull, color, 4.0, true)
	if not is_destroyed:
		draw_arc(Vector2.ZERO, radius * 0.6, _time * 1.5, _time * 1.5 + PI * 1.4, 24, color, 3.0, true)
		draw_circle(Vector2.ZERO, radius * 0.22, color)
	# Health ring around the station.
	draw_arc(Vector2.ZERO, radius + 14.0, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 6.0, true)
	if ratio > 0.0:
		draw_arc(Vector2.ZERO, radius + 14.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 48, color, 6.0, true)


## Player damage can be decimal (1.25): health stays whole and the fraction
## carries over to the next hit, so 4 hits of 1.25 remove exactly 5.
func _whole_damage(raw_amount: float) -> int:
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	return whole
