class_name LeechBody
extends BossPart
## One body of the mother leech. It chases the ship weaving side to side and,
## every few seconds, locks a direction, glows along that lane and charges.
## The MotherLeech owns the bodies, their health and the split.

enum State { CHASE, WINDUP, LUNGE }

const BLOB_POINTS: int = 18
const TAIL_SEGMENTS: int = 3
## Push between overlapping bodies (pixels per second per pixel of overlap).
const SEPARATION: float = 6.0
const PUSH_DAMPING: float = 3.0
## Sprite tints (above 1 = it glows): white flash when hit, bright while charging or brooding.
const HIT_FLASH := Color(2.6, 2.6, 2.6)
const CHARGE_GLOW := Color(1.5, 1.5, 1.5)

var generation: int = 0
var state: State = State.CHASE
## True while the mother picks this body to spit out its brood.
var is_brooding: bool = false

var _boss: MotherLeech
var _age: float = 0.0
var _state_left: float = 0.0
var _lunge_direction: Vector2 = Vector2.RIGHT
var _push: Vector2 = Vector2.ZERO


func setup(boss: MotherLeech) -> void:
	_boss = boss
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Turns the body on as a member of `new_generation` (0 = the whole mother).
func spawn(at: Vector2, new_generation: int, new_health: int, push: Vector2) -> void:
	generation = new_generation
	health = new_health
	radius = _boss.leech_data().body_radius * sqrt(1.0 / float(1 << new_generation))
	contact_damage = _boss.data.contact_damage
	color = _boss.data.color
	global_position = at
	_push = push
	_age = randf() * 10.0
	_enter_chase()
	set_active(true)


func get_speed() -> float:
	var stats: MotherLeechData = _boss.leech_data()
	return stats.speed * (1.0 + stats.split_speed_bonus * float(generation)) * _boss.get_tempo()


## Cancels a charge being prepared (used when the body splits).
func reset_attack() -> void:
	if state != State.CHASE:
		_enter_chase()


func tick(delta: float, target: Node2D) -> void:
	_age += delta
	var stats: MotherLeechData = _boss.leech_data()
	var velocity: Vector2 = Vector2.ZERO
	match state:
		State.CHASE:
			var direction: Vector2 = global_position.direction_to(target.global_position)
			velocity = direction * get_speed()
			if stats.weave_amplitude > 0.0:
				var omega: float = TAU * stats.weave_frequency
				velocity += direction.orthogonal() * cos(_age * omega) * stats.weave_amplitude * omega
			_state_left -= delta
			if _state_left <= 0.0 and not is_brooding:
				_enter_windup(target)
		State.WINDUP:
			_state_left -= delta
			if _state_left <= 0.0:
				state = State.LUNGE
				_state_left = stats.lunge_distance / stats.lunge_speed
		State.LUNGE:
			velocity = _lunge_direction * stats.lunge_speed
			_state_left -= delta
			if _state_left <= 0.0:
				_enter_chase()
	velocity += _push
	_push = _push.move_toward(Vector2.ZERO, _push.length() * PUSH_DAMPING * delta + 1.0)
	var desired: Vector2 = global_position + velocity * delta
	var clamped: Vector2 = _boss.clamp_to_arena(desired, radius)
	if state == State.LUNGE and not clamped.is_equal_approx(desired):
		_enter_chase()  # Hit the arena edge: the charge ends there.
	global_position = clamped
	if velocity.length_squared() > 1.0 and state != State.WINDUP:
		rotation = lerp_angle(rotation, velocity.angle(), minf(1.0, 10.0 * delta))
	queue_redraw()


## Pushes this body and `other` apart if they overlap.
func separate_from(other: LeechBody, delta: float) -> void:
	var offset: Vector2 = global_position - other.global_position
	var overlap: float = radius + other.radius - offset.length()
	if overlap <= 0.0:
		return
	var away: Vector2 = offset.normalized() if offset.length_squared() > 0.01 else Vector2.RIGHT
	var push: Vector2 = away * overlap * SEPARATION * delta * 60.0
	_push += push
	other._push -= push


func _enter_chase() -> void:
	state = State.CHASE
	var stats: MotherLeechData = _boss.leech_data()
	_state_left = stats.lunge_interval / _boss.get_tempo() * randf_range(0.8, 1.2)
	queue_redraw()


func _enter_windup(target: Node2D) -> void:
	var stats: MotherLeechData = _boss.leech_data()
	state = State.WINDUP
	_lunge_direction = global_position.direction_to(target.global_position)
	rotation = _lunge_direction.angle()
	_state_left = stats.lunge_windup / sqrt(_boss.get_tempo())
	var lane_end: Vector2 = _boss.clamp_to_arena(global_position + _lunge_direction * stats.lunge_distance, radius)
	_boss.get_telegraph().warn_line(global_position, lane_end, radius * 2.0, _state_left, color)


func _draw() -> void:
	# Pixel art sprites (PixelDesigns.leech_body / leech_tail); glow only for the effects.
	var glowing: bool = state == State.WINDUP or is_brooding
	var tint: Color = HIT_FLASH if is_flashing() else (CHARGE_GLOW if glowing else Color.WHITE)
	var wobble: float = 1.0 + 0.06 * sin(_age * 5.0)
	var key: String = color.to_html()
	# Tail: shrinking segments that sway behind the body.
	for i: int in TAIL_SEGMENTS:
		var k: float = float(i + 1)
		var sway: float = sin(_age * 4.0 - k) * radius * 0.25
		var size: float = radius * (0.5 - 0.1 * k)
		var tail: Dictionary = PixelDesigns.leech_tail(color)
		PixelShipArt.get_custom("leech_tail|" + key, tail, size * float(tail.span), PixelArt.ENEMY_EDGE) \
				.draw_at(self, Vector2(-radius * (0.7 + 0.45 * k), sway), 0.0, tint)
	if glowing:
		draw_circle(Vector2.ZERO, radius * 1.25 * wobble, Color(color, 0.25))
	var body: Dictionary = PixelDesigns.leech_body(color)
	PixelShipArt.get_custom("leech_body|" + key, body, radius * float(body.span), PixelArt.ENEMY_EDGE) \
			.draw_at(self, Vector2.ZERO, 0.0, tint, Vector2(wobble, 1.0 / wobble))
	# The nucleus near the mouth shines (HDR).
	draw_circle(Vector2(radius * 0.45, 0.0), radius * 0.1, ShipArt.glow(Color.WHITE if glowing else color, self, 0.6))
	if glowing:
		draw_arc(Vector2.ZERO, radius * 1.45, 0.0, TAU, 32, ShipArt.glow(Color(1.0, 1.0, 1.0, 0.8), self), 3.0)
