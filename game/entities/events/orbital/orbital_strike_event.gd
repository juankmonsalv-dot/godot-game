extends FieldEvent
## "Bombardeo orbital": touch the three relays before the first one goes out
## and a strike hits every enemy on screen and wipes their bullets. Each strike
## adds minerals, up to `max_strikes`; between strikes the relays recharge.

const OFF: Texture2D = preload("res://assets/textures/events/relay_off.png")
const ON: Texture2D = preload("res://assets/textures/events/relay_on.png")
const COLOR := Color(0.75, 0.54, 1.0)
const RELAYS: int = 3
const BLAST_TIME: float = 0.6

@export var time_limit: float = 12.0
@export var recharge_time: float = 6.0
@export var max_strikes: int = 3
@export var minerals_per_strike: int = 4
@export var base_damage: int = 300
@export var damage_per_floor: int = 40
@export var touch_radius: float = 52.0
## Distance from the middle of the triangle to each relay.
@export var spread: float = 300.0

var positions: Array[Vector2] = []
var lit: Array[int] = []
var strikes: int = 0
var time_left: float = 0.0
var recharge_left: float = 0.0

var _markers: Array[Node2D] = []
var _strike_delay: float = 0.0
var _blast_left: float = 0.0
var _blast_points: Array[Vector2] = []


func _on_event_start() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	var center: Vector2 = ship_position()
	if context.arena_bounds.has_area():
		var area: Rect2 = context.arena_bounds.grow(-spread - 60.0)
		center = center.clamp(area.position, area.end)
	var turn: float = context.rng.randf() * TAU
	for i: int in RELAYS:
		positions.append(center + Vector2.from_angle(turn + TAU * float(i) / float(RELAYS)) * spread)
		var marker := Node2D.new()
		marker.position = to_local(positions[i])
		add_child(marker)
		_markers.append(marker)
		point_at(marker, "Relé", COLOR)
	_update_status()


func _judge() -> bool:
	return strikes > 0


func _on_event_process(delta: float) -> void:
	_blast_left = maxf(0.0, _blast_left - delta)
	if _strike_delay > 0.0:
		_strike_delay -= delta
		if _strike_delay <= 0.0:
			_strike()
	elif recharge_left > 0.0:
		recharge_left -= delta
	elif strikes < max_strikes:
		if not lit.is_empty():
			time_left -= delta
			if time_left <= 0.0:
				lit.clear()
		for i: int in RELAYS:
			if not lit.has(i) and ship_position().distance_to(positions[i]) <= touch_radius:
				_light(i)
	_update_status()
	queue_redraw()


func _light(index: int) -> void:
	if lit.is_empty():
		time_left = time_limit
	lit.append(index)
	play_sound(&"relay_on", positions[index])
	NeonFx.ring(positions[index], COLOR, 60.0)
	if lit.size() == RELAYS:
		_strike_delay = 0.35
		play_sound(&"orbital_blast", ship_position())


func _strike() -> void:
	strikes += 1
	reward.minerals += minerals_per_strike
	_blast_left = BLAST_TIME
	_blast_points.clear()
	recharge_left = recharge_time
	lit.clear()
	NeonFx.shake(0.6)
	var view: Rect2 = _view()
	if context.spawner != null:
		context.spawner.get_projectile_pool().clear()
		for enemy: Enemy in context.spawner.get_active_enemies():
			if enemy.is_active and view.has_point(enemy.global_position):
				_blast_points.append(enemy.global_position)
				NeonFx.explosion(enemy.global_position, COLOR, 22.0)
				enemy.take_damage(base_damage + damage_per_floor * context.floor_number)
	if strikes >= max_strikes:
		for marker: Node2D in _markers:
			stop_pointing_at(marker)


func _view() -> Rect2:
	if context.camera is RunCamera:
		return (context.camera as RunCamera).get_view_rect()
	return Rect2(ship_position() - Vector2(480.0, 270.0), Vector2(960.0, 540.0))


func _update_status() -> void:
	var text: String = "Relés %d/%d · Bombardeos %d/%d" % [lit.size(), RELAYS, strikes, max_strikes]
	if strikes >= max_strikes:
		text = "Bombardeos agotados"
	elif _strike_delay > 0.0:
		text = "¡Bombardeo en camino!"
	elif recharge_left > 0.0:
		text = "Relés recargando: %d s" % ceili(recharge_left)
	elif not lit.is_empty():
		text = "Relés %d/%d · Se apagan en %d s" % [lit.size(), RELAYS, ceili(time_left)]
	if text != status_text:
		set_status(text)


func _draw() -> void:
	for i: int in lit.size() - 1:
		draw_dashed_line(to_local(positions[lit[i]]), to_local(positions[lit[i + 1]]), Color(COLOR, 0.8), 2.0, 12.0)
	if lit.size() == RELAYS:
		draw_dashed_line(to_local(positions[lit[2]]), to_local(positions[lit[0]]), Color(COLOR, 0.8), 2.0, 12.0)
	var ready_now: bool = recharge_left <= 0.0 and strikes < max_strikes
	for i: int in RELAYS:
		var at: Vector2 = to_local(positions[i])
		var is_lit: bool = lit.has(i)
		if ready_now and not is_lit:
			draw_arc(at, touch_radius, 0.0, TAU, 40, Color(COLOR, 0.3 + 0.2 * sin(elapsed * 4.0)), 2.0)
		var texture: Texture2D = ON if is_lit else OFF
		var size: Vector2 = texture.get_size() * PixelArt.TEXEL
		draw_texture_rect(texture, Rect2(at - size * 0.5, size), false, Color.WHITE if ready_now or is_lit else Color(0.6, 0.6, 0.65))
	if _blast_left > 0.0:
		var t: float = _blast_left / BLAST_TIME
		for point: Vector2 in _blast_points:
			var at: Vector2 = to_local(point)
			draw_line(at + Vector2(0.0, -700.0), at, Color(COLOR, 0.5 * t), 16.0 * t)
			draw_line(at + Vector2(0.0, -700.0), at, Color(1.6, 1.5, 1.8, t), 5.0 * t)
