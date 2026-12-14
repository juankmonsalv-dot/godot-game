class_name SolarStorm
extends FloorEvent
## Hazard: stripes of the arena (1/12 of the screen tall, straight or
## diagonal) light up as a clear warning and then a solar ray sweeps them.
## The ray does no damage: it either slows the ship's engines for a while or
## jams one card slot (that card cannot be played until it recovers).
## Stripes are aimed near the ship so the player has to move out of them.
## One node draws every stripe; no physics, just a distance check per beam.

enum Effect { SLOW, JAM }

## Seconds between strikes at the start and at the end of the ramp.
@export var strike_interval_start: float = 5.0
@export var strike_interval_end: float = 3.2
@export var ramp_time: float = 50.0
## Warning before the ray (stripe glows and blinks faster).
@export var warning_time: float = 1.6
## How long the ray burns.
@export var beam_time: float = 0.35
## Stripes per strike: 1 at first, up to this many later.
@export var max_stripes: int = 3
## Stripe width as a fraction of the screen height.
@export var width_fraction: float = 1.0 / 12.0
## Ship slow: fraction of move_speed taken away, and for how long.
@export_range(0.0, 0.9) var slow_amount: float = 0.5
@export var slow_time: float = 4.0
## Jammed card slot duration.
@export var jam_time: float = 6.0
## Hit circle of the ship (pixels).
@export var ship_radius: float = 14.0

const KEY_HINTS: Array[String] = ["Q", "E", "R"]
const COLOR_WARNING := Color(1.0, 0.8, 0.2)
const COLOR_BEAM := Color(1.0, 0.95, 0.7)

class Stripe:
	var center: Vector2
	var direction: Vector2
	var time: float = 0.0
	var hit_done: bool = false

var stripes: Array[Stripe] = []
## Hits taken this floor (tests and stats).
var hits_taken: int = 0

var _next_strike: float = 0.0
var _half_width: float = 37.5
var _length: float = 4000.0
var _slow_left: float = 0.0
var _slow_delta: float = 0.0


func _on_event_start() -> void:
	_half_width = context.screen_size.y * width_fraction * 0.5
	_length = context.arena_bounds.size.length() + 200.0
	_next_strike = 2.0


func _on_event_process(delta: float) -> void:
	_next_strike -= delta
	if _next_strike <= 0.0:
		var ramp: float = clampf(elapsed / maxf(ramp_time, 0.01), 0.0, 1.0)
		_next_strike = lerpf(strike_interval_start, strike_interval_end, ramp)
		var count: int = 1 + int(ramp * float(max_stripes - 1) + context.rng.randf() * 0.5)
		for i: int in mini(count, max_stripes):
			add_stripe_near_player()
	_update_stripes(delta)
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			_end_slow()
	queue_redraw()


## A stripe through a point near the ship, horizontal, vertical or diagonal.
func add_stripe_near_player() -> Stripe:
	var origin: Vector2 = context.arena_bounds.get_center()
	if is_instance_valid(context.player):
		origin = context.player.global_position
	var offset: Vector2 = Vector2(context.rng.randf_range(-1.0, 1.0), context.rng.randf_range(-1.0, 1.0)) * 160.0
	var angle: float = float(context.rng.randi() % 4) * PI * 0.25 + context.rng.randf_range(-0.12, 0.12)
	return add_stripe(origin + offset, Vector2.from_angle(angle))


func add_stripe(center: Vector2, direction: Vector2) -> Stripe:
	var stripe := Stripe.new()
	stripe.center = center
	stripe.direction = direction.normalized()
	stripes.append(stripe)
	Sfx.play(&"solar_stripe")
	return stripe


## True when the ship's circle overlaps the stripe.
func is_in_stripe(stripe: Stripe, point: Vector2) -> bool:
	var distance: float = absf((point - stripe.center).dot(stripe.direction.orthogonal()))
	return distance <= _half_width + ship_radius


func is_ship_slowed() -> bool:
	return _slow_left > 0.0


func _update_stripes(delta: float) -> void:
	var player: Player = context.player
	for i: int in range(stripes.size() - 1, -1, -1):
		var stripe: Stripe = stripes[i]
		stripe.time += delta
		if stripe.time >= warning_time + beam_time:
			stripes.remove_at(i)
			continue
		if stripe.time >= warning_time and not stripe.hit_done and is_instance_valid(player) \
				and not player.is_dead and is_in_stripe(stripe, player.global_position):
			stripe.hit_done = true
			_strike_ship()


func _strike_ship() -> void:
	hits_taken += 1
	var effect: Effect = Effect.SLOW if context.rng.randf() < 0.5 else Effect.JAM
	if effect == Effect.JAM and not _jam_random_slot():
		effect = Effect.SLOW
	if effect == Effect.SLOW:
		_start_slow()
		set_status("¡Rayo solar! Motores al %d %% durante %d s" % [roundi((1.0 - slow_amount) * 100.0), roundi(slow_time)])


func _jam_random_slot() -> bool:
	var hand: CardHand = context.card_hand
	if hand == null:
		return false
	var free: Array[int] = []
	for slot: int in hand.hand_size:
		if not hand.is_slot_jammed(slot) and slot < hand.hand.size() and hand.hand[slot] != null:
			free.append(slot)
	if free.is_empty():
		return false
	var slot: int = free[context.rng.randi() % free.size()]
	hand.jam_slot(slot, jam_time)
	set_status("¡Rayo solar! Carta %s bloqueada %d s" % [KEY_HINTS[slot] if slot < KEY_HINTS.size() else str(slot + 1), roundi(jam_time)])
	return true


## Slows do not stack: a second hit only restarts the timer.
func _start_slow() -> void:
	var player: Player = context.player
	if not is_instance_valid(player):
		return
	if _slow_left <= 0.0:
		_slow_delta = player.move_speed * slow_amount
		player.move_speed -= _slow_delta
	_slow_left = slow_time


func _end_slow() -> void:
	_slow_left = 0.0
	if is_instance_valid(context.player):
		context.player.move_speed += _slow_delta
	_slow_delta = 0.0


func _on_event_stop() -> void:
	_end_slow()
	stripes.clear()
	queue_redraw()


func _draw() -> void:
	var half_length: float = _length * 0.5
	for stripe: Stripe in stripes:
		draw_set_transform(to_local(stripe.center), stripe.direction.angle())
		var rect := Rect2(-half_length, -_half_width, _length, _half_width * 2.0)
		if stripe.time < warning_time:
			var t: float = stripe.time / warning_time
			# Blinks faster as the ray gets close.
			var blink: float = 0.5 + 0.5 * sin(stripe.time * lerpf(8.0, 30.0, t))
			draw_rect(rect, Color(COLOR_WARNING, 0.06 + 0.16 * t * blink))
			draw_line(Vector2(-half_length, -_half_width), Vector2(half_length, -_half_width), Color(COLOR_WARNING, 0.5 + 0.5 * blink), 3.0)
			draw_line(Vector2(-half_length, _half_width), Vector2(half_length, _half_width), Color(COLOR_WARNING, 0.5 + 0.5 * blink), 3.0)
		else:
			var fade: float = 1.0 - (stripe.time - warning_time) / beam_time
			draw_rect(rect, Color(COLOR_BEAM, 0.75 * fade))
			draw_rect(Rect2(-half_length, -_half_width * 0.35, _length, _half_width * 0.7), Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO, 0.0)
