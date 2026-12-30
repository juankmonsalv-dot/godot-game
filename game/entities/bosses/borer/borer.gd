class_name Borer
extends StagedBoss
## La Tuneladora. Tunnel: a lane is painted, then it charges along it. Rockfall:
## shadows and then rocks. Dynamite: rocks that blink and blow up; shot in time
## they blow up early, and beside the borer they hurt it.

const DYNAMITE_COLOR := Color(1.0, 0.45, 0.2)

var dynamite: Array[BossPart] = []
## Charges left to run: {from, to}. Global.
var tunnels: Array[Dictionary] = []

var _fuses: Dictionary = {}
var _is_drilling: bool = false


func borer_data() -> BorerData:
	return data as BorerData


func is_drilling() -> bool:
	return _is_drilling


func get_dynamite() -> Array[BossPart]:
	return dynamite.filter(func(part: BossPart) -> bool: return part.is_active)


func _build() -> void:
	super()
	for i: int in borer_data().charges * 2:
		var part: BossPart = new_part(22.0, 0, _on_dynamite_hit)
		part.top_level = true
		dynamite.append(part)


func _next_attack() -> float:
	var turn: int = attacks % (3 if phase >= 1 else 2)
	if turn == 1:
		return _tunnel()
	return _rockfall() if turn == 0 else _plant()


## A lane through the ship; in the last phase, a second one crosses it.
func _tunnel() -> float:
	var stats: BorerData = borer_data()
	var windup: float = stats.tunnel_windup / sqrt(get_tempo())
	var way: Vector2 = to_ship()
	tunnels = [_lane(global_position, way)]
	if is_last_phase():
		var first: Dictionary = tunnels[0]
		var start: Vector2 = first.to
		tunnels.append(_lane(start, start.direction_to(ship_position()).rotated(0.9)))
	var length: float = windup
	for lane: Dictionary in tunnels:
		get_telegraph().warn_line(lane.from, lane.to, stats.body_radius * 2.0, length, data.color)
		length += (lane.from as Vector2).distance_to(lane.to) / stats.tunnel_speed + 0.35
	face(way)
	charging = true
	Sfx.play_at(&"borer_drill", global_position)
	after(windup, func() -> void:
		charging = false
		_is_drilling = true)
	return length


func _lane(from: Vector2, way: Vector2) -> Dictionary:
	return {from = from, to = clamp_to_arena(from + way * borer_data().tunnel_length, data.arena_margin)}


func _rockfall() -> float:
	var stats: BorerData = borer_data()
	for i: int in stats.falls + phase:
		var spot: Vector2 = ship_position()
		if i > 0:
			spot += Vector2.from_angle(randf() * TAU) * randf_range(140.0, 340.0)
		get_hazards().add_blast(clamp_to_arena(spot, 40.0), stats.fall_radius, stats.fall_windup + float(i) * 0.12, Balance.HULL_UNIT, data.color, _on_rock_landed)
	return stats.fall_windup + 0.5


func _on_rock_landed(center: Vector2) -> void:
	Sfx.play_at(&"meteor_crack", center)
	fire_ring(center, 5, randf() * TAU, 0.8)


func _plant() -> float:
	var stats: BorerData = borer_data()
	var turn: float = randf() * TAU
	for i: int in stats.charges:
		var free: Array[BossPart] = dynamite.filter(func(part: BossPart) -> bool: return not part.is_active)
		if free.is_empty():
			break
		var part: BossPart = free[0]
		part.global_position = clamp_to_arena(ship_position() + Vector2.from_angle(turn + TAU * float(i) / float(stats.charges)) * 210.0, 50.0)
		part.health = stats.charge_health
		part.set_active(true)
		_fuses[part] = stats.fuse
		get_telegraph().warn_circle(part.global_position, stats.dynamite_radius, stats.fuse, DYNAMITE_COLOR)
	return 1.4


func _on_dynamite_hit(part: BossPart, amount: int) -> void:
	part.health -= amount
	if part.health <= 0 and part.is_active:
		_blow_up(part)


func _blow_up(part: BossPart) -> void:
	var center: Vector2 = part.global_position
	var radius: float = borer_data().dynamite_radius
	part.set_active(false)
	_fuses.erase(part)
	NeonFx.explosion(center, DYNAMITE_COLOR, radius)
	Sfx.play_at(&"borer_dynamite", center)
	AsteroidField.break_any(center, radius)
	hurt_target_near(center, radius, Balance.HULL_UNIT)
	if center.distance_to(global_position) < radius + body.radius:
		apply_damage(roundi(float(max_health) * borer_data().dynamite_self_damage))


func _fight(delta: float) -> void:
	super(delta)
	for part: BossPart in _fuses.keys():
		if is_fighting:
			_fuses[part] -= delta
			if _fuses[part] <= 0.0:
				_blow_up(part)


func _move(delta: float) -> void:
	if charging:
		return
	if not _is_drilling:
		super(delta)
		face(to_ship())
		return
	var lane: Dictionary = tunnels[0]
	face((lane.from as Vector2).direction_to(lane.to))
	global_position = global_position.move_toward(lane.to, borer_data().tunnel_speed * delta)
	AsteroidField.break_any(global_position, body.radius)
	if global_position.is_equal_approx(lane.to):
		tunnels.pop_front()
		_is_drilling = not tunnels.is_empty()


func _draw_over() -> void:
	for part: BossPart in get_dynamite():
		var at: Vector2 = (part.global_position - global_position).round()
		# It blinks faster and faster.
		var left: float = _fuses.get(part, 0.0)
		var lit: bool = part.is_flashing() or fposmod(12.0 / (left + 0.6), 1.0) < 0.5
		for i: int in 3:
			draw_rect(Rect2(at + Vector2(-19.0 + 13.0 * float(i), -17.0), Vector2(12.0, 34.0)), Color(0.08, 0.02, 0.03))
			draw_rect(Rect2(at + Vector2(-17.0 + 13.0 * float(i), -15.0), Vector2(8.0, 30.0)), Color(1.0, 0.9, 0.6) if lit else Color(0.85, 0.16, 0.12))
		draw_rect(Rect2(at + Vector2(-21.0, -4.0), Vector2(42.0, 8.0)), Color(1.0, 0.86, 0.1))
		draw_line(at + Vector2(0.0, -17.0), at + Vector2(9.0, -29.0), Color(0.9, 0.85, 0.7), 3.0)
		draw_circle(at + Vector2(9.0, -29.0), 4.0 if lit else 2.0, Color(1.0, 0.8, 0.3))
