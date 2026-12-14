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
	# Neon vector style (see ShipArt): dark fill, glowing outlines, bright nucleus.
	var glowing: bool = state == State.WINDUP or is_brooding
	var line_color: Color = Color.WHITE if is_flashing() else color
	var width: float = clampf(radius * 0.06, 1.5, 3.5)
	var wobble: float = 1.0 + 0.06 * sin(_age * 5.0)
	# Tail: shrinking segments that sway behind the body.
	for i: int in TAIL_SEGMENTS:
		var k: float = float(i + 1)
		var sway: float = sin(_age * 4.0 - k) * radius * 0.25
		var center := Vector2(-radius * (0.7 + 0.45 * k), sway)
		var size: float = radius * (0.5 - 0.1 * k)
		draw_circle(center, size, Color(color.darkened(ShipArt.FILL_DARKEN), ShipArt.FILL_ALPHA))
		draw_arc(center, size, 0.0, TAU, 16, ShipArt.glow(line_color.darkened(0.15 * k), self), width * 0.8)
		draw_circle(center, size * 0.22, ShipArt.glow(color, self))
	if glowing:
		draw_circle(Vector2.ZERO, radius * 1.25 * wobble, Color(color, 0.25))
	var points := PackedVector2Array()
	for i: int in BLOB_POINTS:
		var angle: float = TAU * float(i) / float(BLOB_POINTS)
		var ripple: float = 1.0 + 0.05 * sin(angle * 3.0 + _age * 6.0)
		points.append(Vector2(cos(angle) * radius * 1.15 * wobble, sin(angle) * radius * 0.85 / wobble) * ripple)
	draw_colored_polygon(points, Color(color.darkened(ShipArt.FILL_DARKEN), ShipArt.FILL_ALPHA))
	points.append(points[0])
	if not ShipArt.is_hdr(self):
		draw_polyline(points, Color(line_color, ShipArt.HALO_ALPHA), width * 3.0)
	draw_polyline(points, ShipArt.glow(line_color, self, 0.7), width)
	# Ribs, then the nucleus near the mouth.
	var rib: Color = ShipArt.glow(Color(color, 0.8), self, 0.55)
	for x: float in [0.15, -0.42]:
		draw_polyline(PackedVector2Array([Vector2(radius * (x + 0.12), -radius * 0.7 / wobble),
				Vector2(radius * x, 0.0), Vector2(radius * (x + 0.12), radius * 0.7 / wobble)]), rib, width * 0.5)
	var nucleus: Color = Color.WHITE if glowing else color
	draw_circle(Vector2(radius * 0.45, 0.0), radius * 0.26, ShipArt.glow(nucleus, self, 0.6))
	draw_circle(Vector2(radius * 0.45, 0.0), radius * 0.13, ShipArt.glow(Color.WHITE, self))
	if glowing:
		draw_arc(Vector2.ZERO, radius * 1.45, 0.0, TAU, 32, ShipArt.glow(Color(1.0, 1.0, 1.0, 0.8), self), 3.0)
