extends FieldEvent
## "Carrera de aros": fly through the rings in order while the wave attacks.
## Each ring waits a few seconds; if it runs out it is missed and the next one
## lights up. Every ring gives a short speed boost. Enough rings = money; all
## of them = a card too.

const TEXTURE: Texture2D = preload("res://assets/textures/events/race_ring.png")
const COLOR := Color(1.0, 0.48, 0.72)

@export var ring_count: int = 8
## Rings needed for the reward (the card needs all of them).
@export var rings_to_win: int = 5
@export var first_ring_time: float = 8.0
@export var ring_time: float = 5.0
@export var ring_radius: float = 62.0
@export var min_step: float = 340.0
@export var max_step: float = 480.0
@export var boost: float = 0.4
@export var boost_time: float = 1.0

var positions: Array[Vector2] = []
var current: int = 0
var caught: int = 0
var time_left: float = 0.0

var _marker: Node2D
var _boost_left: float = 0.0
var _boost_amount: float = 0.0
var _last_ship: Vector2 = Vector2.ZERO


func _on_event_start() -> void:
	hold_floor()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	_plan_course()
	_marker = Node2D.new()
	_marker.position = to_local(positions[0])
	add_child(_marker)
	point_at(_marker, "Aro", COLOR)
	time_left = first_ring_time
	_last_ship = ship_position()
	_update_status()


func _judge() -> bool:
	return caught >= rings_to_win


func is_over() -> bool:
	return current >= positions.size()


func _on_event_process(delta: float) -> void:
	if _boost_left > 0.0:
		_boost_left -= delta
		if _boost_left <= 0.0:
			_end_boost()
	if is_over():
		return
	time_left -= delta
	var ship: Vector2 = ship_position()
	# Segment check: a boosted ship never jumps over the ring.
	if Geometry2D.get_closest_point_to_segment(positions[current], _last_ship, ship).distance_to(positions[current]) <= ring_radius:
		_catch_ring()
	elif time_left <= 0.0:
		_next_ring()
	_last_ship = ship
	_update_status()
	queue_redraw()


func _on_event_stop() -> void:
	_end_boost()
	super()


## A path that turns gently and stays inside the arena.
func _plan_course() -> void:
	var at: Vector2 = ship_position()
	var heading: float = context.rng.randf() * TAU
	var area: Rect2 = context.arena_bounds.grow(-150.0) if context.arena_bounds.has_area() else Rect2(at - Vector2.ONE * 900.0, Vector2.ONE * 1800.0)
	for i: int in ring_count:
		var next: Vector2 = at
		for attempt: int in 24:
			var turn: float = context.rng.randf_range(-0.9, 0.9) * (1.0 + float(attempt) * 0.15)
			next = at + Vector2.from_angle(heading + turn) * context.rng.randf_range(min_step, max_step)
			if area.has_point(next):
				break
		next = next.clamp(area.position, area.end)
		heading = at.angle_to_point(next)
		positions.append(next)
		at = next


func _catch_ring() -> void:
	caught += 1
	NeonFx.ring(positions[current], COLOR, ring_radius * 1.4)
	play_sound(&"race_ring", positions[current])
	if context.player != null and _boost_amount == 0.0:
		_boost_amount = context.player.move_speed * boost
		context.player.move_speed += _boost_amount
	_boost_left = boost_time
	_next_ring()


func _next_ring() -> void:
	current += 1
	time_left = ring_time
	if is_over():
		stop_pointing_at(_marker)
		if caught == positions.size():
			reward.bonus_cards += 1
		set_status("¡Carrera perfecta! %d aros" % caught if caught == positions.size() else "Carrera terminada: %d/%d aros" % [caught, positions.size()])
		queue_redraw()
		release_floor()
	else:
		_marker.position = to_local(positions[current])


func _end_boost() -> void:
	_boost_left = 0.0
	if _boost_amount != 0.0 and context.player != null:
		context.player.move_speed -= _boost_amount
	_boost_amount = 0.0


func _update_status() -> void:
	if is_over():
		return
	var text: String = "Aro %d de %d · Cruzados %d · %d s" % [current + 1, positions.size(), caught, ceili(maxf(0.0, time_left))]
	if text != status_text:
		set_status(text)


func _draw() -> void:
	if is_over():
		return
	var size: Vector2 = TEXTURE.get_size() * PixelArt.TEXEL
	if current + 1 < positions.size():
		var next: Vector2 = to_local(positions[current + 1])
		draw_dashed_line(to_local(positions[current]), next, Color(COLOR, 0.35), 2.0, 14.0)
		draw_texture_rect(TEXTURE, Rect2(next - size * 0.4, size * 0.8), false, Color(0.6, 0.6, 0.7, 0.4))
	var at: Vector2 = to_local(positions[current])
	var total: float = first_ring_time if current == 0 else ring_time
	draw_circle(at, ring_radius * 0.8, Color(COLOR, 0.07 + 0.04 * sin(elapsed * 6.0)))
	draw_texture_rect(TEXTURE, Rect2(at - size * 0.5, size), false, Color(1.25, 1.25, 1.25))
	draw_arc(at, ring_radius * 0.72, -PI * 0.5, -PI * 0.5 + TAU * clampf(time_left / total, 0.0, 1.0), 40, Color(COLOR, 0.9), 3.0)
