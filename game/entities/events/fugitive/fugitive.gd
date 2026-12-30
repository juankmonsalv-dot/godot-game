class_name Fugitive
extends Area2D
## Fast, valuable ship that runs from the player (the hunt event). It does not
## shoot or ram: it flees, sprints when the ship gets close and, if it is not
## destroyed before `escape_time`, jumps away (escaped). Destroying it emits
## caught. Layer 2 (enemies) so every weapon hits it; mask 0, it touches
## nothing. Stays inside `bounds` (the arena), sliding along the edges, so a
## cornered fugitive can be caught.

signal caught(fugitive: Fugitive)
signal escaped(fugitive: Fugitive)
signal health_changed(health: int, max_health: int)

const ENEMY_LAYER: int = 1 << 1
## How far from the edge it starts turning back inward.
const EDGE_AVOID_DISTANCE: float = 260.0
const HIT_FLASH_TIME: float = 0.08
const JUMP_TIME: float = 0.6

@export var max_health: int = 750
## Normal running speed (the ship flies at 320).
@export var speed: float = 255.0
## Short burst when the ship gets within `sprint_trigger_distance`.
@export var sprint_speed: float = 560.0
@export var sprint_time: float = 0.7
@export var sprint_cooldown: float = 2.6
@export var sprint_trigger_distance: float = 330.0
## Beyond this distance it stops running and drifts, so it can be chased down.
@export var calm_distance: float = 1100.0
## Seconds until it jumps away.
@export var escape_time: float = 35.0
@export var radius: float = 18.0
@export var color: Color = Color(1.0, 0.85, 0.2)

var health: int = 0
## Fraction of decimal damage not removed yet (see _whole_damage).
var _damage_carry: float = 0.0
var time_left: float = 0.0
var is_running: bool = false
## Play area it must stay in (global). Empty = no limit.
var bounds: Rect2 = Rect2()

var _target: Node2D
var _velocity: Vector2 = Vector2.ZERO
var _sprint_left: float = 0.0
var _sprint_cooldown_left: float = 0.0
var _flash_left: float = 0.0
var _jump_left: float = 0.0
var _wander_angle: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	monitoring = false
	var shape := CircleShape2D.new()
	shape.radius = radius
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	_rng.randomize()
	_wander_angle = _rng.randf() * TAU
	set_physics_process(false)


## Puts it in play at `start_position`, running from `target`.
func start(target: Node2D, start_position: Vector2, play_bounds: Rect2) -> void:
	_target = target
	bounds = play_bounds
	global_position = start_position
	health = max_health
	time_left = escape_time
	is_running = true
	_jump_left = 0.0
	set_physics_process(true)
	health_changed.emit(health, max_health)


func take_damage(raw_amount: float) -> void:
	if not is_running or raw_amount <= 0.0:
		return
	health = maxi(0, health - _whole_damage(raw_amount))
	_flash_left = HIT_FLASH_TIME
	health_changed.emit(health, max_health)
	if health == 0:
		_finish()
		caught.emit(self)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _jump_left > 0.0:
		_jump_left -= delta
		queue_redraw()
		if _jump_left <= 0.0:
			_finish()
			escaped.emit(self)
		return
	time_left -= delta
	if time_left <= 0.0:
		_start_jump()
		return
	_sprint_left = maxf(0.0, _sprint_left - delta)
	_sprint_cooldown_left = maxf(0.0, _sprint_cooldown_left - delta)
	_flash_left = maxf(0.0, _flash_left - delta)
	var desired: Vector2 = _desired_velocity(delta)
	_velocity = _velocity.lerp(desired, 1.0 - exp(-6.0 * delta))
	var next: Vector2 = global_position + _velocity * delta
	if bounds.has_area():
		var inner: Rect2 = bounds.grow(-radius)
		next = next.clamp(inner.position, inner.end)
	global_position = next
	if _velocity.length_squared() > 1.0:
		rotation = _velocity.angle()
	queue_redraw()


func _desired_velocity(delta: float) -> Vector2:
	_wander_angle += _rng.randf_range(-2.0, 2.0) * delta
	var wander: Vector2 = Vector2.from_angle(_wander_angle)
	if not is_instance_valid(_target):
		return wander * speed * 0.4
	var away: Vector2 = _target.global_position.direction_to(global_position)
	var distance: float = _target.global_position.distance_to(global_position)
	if distance < sprint_trigger_distance and _sprint_cooldown_left <= 0.0:
		_sprint_left = sprint_time
		_sprint_cooldown_left = sprint_cooldown
	var run_speed: float = sprint_speed if _sprint_left > 0.0 else speed
	var heading: Vector2
	if distance > calm_distance:
		heading = (wander + away * 0.3).normalized()
		run_speed = speed * 0.45
	else:
		heading = (away + wander * 0.35).normalized()
	heading = (heading + _edge_push() * 1.4).normalized()
	return heading * run_speed


## Points back inward near the edges, stronger the closer it gets.
func _edge_push() -> Vector2:
	if not bounds.has_area():
		return Vector2.ZERO
	var push := Vector2.ZERO
	var p: Vector2 = global_position
	push.x += clampf(1.0 - (p.x - bounds.position.x) / EDGE_AVOID_DISTANCE, 0.0, 1.0)
	push.x -= clampf(1.0 - (bounds.end.x - p.x) / EDGE_AVOID_DISTANCE, 0.0, 1.0)
	push.y += clampf(1.0 - (p.y - bounds.position.y) / EDGE_AVOID_DISTANCE, 0.0, 1.0)
	push.y -= clampf(1.0 - (bounds.end.y - p.y) / EDGE_AVOID_DISTANCE, 0.0, 1.0)
	return push


func _start_jump() -> void:
	_jump_left = JUMP_TIME
	(get_child(0) as CollisionShape2D).set_deferred(&"disabled", true)


func _finish() -> void:
	is_running = false
	set_physics_process(false)
	hide()
	(get_child(0) as CollisionShape2D).set_deferred(&"disabled", true)


func _draw() -> void:
	var body_color: Color = Color.WHITE if _flash_left > 0.0 else color
	if _jump_left > 0.0:
		# Charging the jump: the hull stretches into a streak.
		var t: float = 1.0 - _jump_left / JUMP_TIME
		draw_line(Vector2(-radius * (1.0 + t * 6.0), 0.0), Vector2(radius * 1.4, 0.0), body_color, radius * (1.0 - t))
		return
	var r: float = radius
	var ship: Dictionary = PixelDesigns.simple_ship(PackedVector2Array([Vector2(1.3, 0.0), Vector2(-1.0, -0.8),
			Vector2(-0.4, 0.0), Vector2(-1.0, 0.8)]), color, [[Vector2(0.35, 0.0), 0.2]])
	PixelShipArt.get_custom("fugitive|" + color.to_html(), ship, r * float(ship.span), PixelArt.NEUTRAL_EDGE) \
			.draw_at(self, Vector2.ZERO, 0.0, Color(2.6, 2.6, 2.6) if _flash_left > 0.0 else Color.WHITE)
	draw_circle(Vector2(-r * 0.9, 0.0), r * 0.35 if _sprint_left > 0.0 else r * 0.2, Color(2.0, 1.0, 0.2))
	# Health bar and the escape countdown ring, drawn upright.
	draw_set_transform(Vector2.ZERO, -rotation)
	var ratio: float = float(health) / float(maxi(1, max_health))
	draw_rect(Rect2(-r, -r * 2.0, r * 2.0, 4.0), Color(0.2, 0.2, 0.2, 0.8))
	draw_rect(Rect2(-r, -r * 2.0, r * 2.0 * ratio, 4.0), color)
	draw_arc(Vector2.ZERO, r * 1.8, -PI * 0.5, -PI * 0.5 + TAU * clampf(time_left / escape_time, 0.0, 1.0),
			32, Color(color, 0.5), 2.0)
	draw_set_transform(Vector2.ZERO)


## Player damage can be decimal (1.25): health stays whole and the fraction
## carries over to the next hit, so 4 hits of 1.25 remove exactly 5.
func _whole_damage(raw_amount: float) -> int:
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	return whole
