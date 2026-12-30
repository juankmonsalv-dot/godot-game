class_name Midnight
extends StagedBoss
## Medianoche. The dial on the ground shows the hour (lit marks) and a gold line
## runs round it: when it closes, the hour strikes. Hours 1-4 loose frozen
## needles, 5-8 the minute hand sweeps the red part, 9-12 both. Then it rests.
## Everything outside the dial hurts, and the dial shrinks each phase: the fight is up close.

## Wide enough to cover the arena from any point.
const OUTSIDE_WIDTH: float = 2600.0
## The night outside, from the rim outward.
const NIGHT: Array[Color] = [Color(0.12, 0.13, 0.4, 0.5), Color(0.08, 0.08, 0.3, 0.7), Color(0.045, 0.045, 0.2, 0.86), Color(0.02, 0.02, 0.1, 0.96)]
const NIGHT_STEP: float = 34.0
const STAR_CELL: float = 90.0

## The bell rings this long after its sound starts.
const HOUR_SOUND_LEAD: float = 0.9

## Hours struck: 0 to 12.
var hour: int = 0
var rest_left: float = 0.0
## Current radius of the dial, the safe ground.
var dial_radius: float = 0.0
## Part the hand will sweep on the next stroke (radians); NAN when none.
var sweep_from: float = NAN

var _outside_left: float = 0.0
var _hour_left: float = 0.0
var _hour_length: float = 1.0
var _swept_left: float = 0.0
var _swept_from: float = 0.0
## Needles waiting: {place, way, left}. Global, only for the lines on the ground.
var _needles: Array[Dictionary] = []


func midnight_data() -> MidnightData:
	return data as MidnightData


func is_resting() -> bool:
	return rest_left > 0.0


func is_outside(point: Vector2) -> bool:
	return point.distance_to(global_position) > dial_radius


func _on_fight_started() -> void:
	super()
	dial_radius = midnight_data().dial_start_radius
	_outside_left = midnight_data().outside_grace


## Closes toward the radius of this phase and hurts whoever stays out.
func _update_dial(delta: float) -> void:
	var stats: MidnightData = midnight_data()
	var goal: float = stats.dial_radii[mini(phase, stats.dial_radii.size() - 1)]
	dial_radius = move_toward(dial_radius, goal, stats.dial_close_speed * delta)
	if not is_outside(ship_position()):
		_outside_left = stats.outside_grace
		return
	_outside_left -= delta
	if _outside_left <= 0.0:
		_outside_left = stats.outside_interval
		hurt_target(stats.outside_damage)


func _on_body_hit(_part: BossPart, amount: int) -> void:
	apply_damage(roundi(float(amount) * (midnight_data().rest_damage if is_resting() else 1.0)))


func _fight(delta: float) -> void:
	_update_dial(delta)
	rest_left -= delta
	_hour_left -= delta
	_swept_left -= delta
	for i: int in range(_needles.size() - 1, -1, -1):
		_needles[i].left -= delta
		if _needles[i].left <= 0.0:
			_needles.remove_at(i)
	super(delta)


## Each "attack" is one hour.
func _next_attack() -> float:
	if hour >= 12:
		hour = 0
		rest_left = midnight_data().rest_time
		Sfx.play(&"midnight_rest")
		return midnight_data().rest_time
	_hour_length = midnight_data().hour_time / sqrt(get_tempo())
	_hour_left = _hour_length
	var next: int = hour + 1
	if next <= 4 or next >= 9:
		_place_needles()
	if next >= 5:
		# Always a slice, never the whole dial, and the ship starts inside it.
		sweep_from = to_ship().angle() - deg_to_rad(midnight_data().hand_degrees) * randf_range(0.3, 0.7)
	# Three ticks and, exactly on the stroke, the bell.
	after(_hour_length - HOUR_SOUND_LEAD, func() -> void: Sfx.play(&"midnight_hour"))
	after(_hour_length, _strike)
	return _hour_length


func _place_needles() -> void:
	var stats: MidnightData = midnight_data()
	var count: int = stats.needles + phase * 3
	var center: Vector2 = ship_position()
	var turn: float = randf() * TAU
	for i: int in count:
		var place: Vector2 = center + Vector2.from_angle(turn + TAU * float(i) / float(count)) * stats.needle_distance
		# They cross beside the ship: standing still is never the answer, one step is.
		var way: Vector2 = place.direction_to(center + Vector2.from_angle(randf() * TAU) * 40.0)
		if fire_held(place, way, _hour_length, 1.5) != null:
			_needles.append({place = place, way = way, left = _hour_length})


func _strike() -> void:
	hour += 1
	NeonFx.ring(global_position, data.color, 110.0)
	if is_nan(sweep_from):
		return
	_swept_from = sweep_from
	_swept_left = 0.3
	sweep_from = NAN
	if is_in_sweep(ship_position(), _swept_from):
		hurt_target(midnight_data().hand_damage)


func is_in_sweep(point: Vector2, from: float) -> bool:
	var away: Vector2 = point - global_position
	return away.length() <= dial_radius \
			and fposmod(away.angle() - from, TAU) <= deg_to_rad(midnight_data().hand_degrees)


func _move(delta: float) -> void:
	if not is_resting():
		super(delta)


func _draw_under() -> void:
	var stats: MidnightData = midnight_data()
	var radius: float = dial_radius
	_draw_outside()
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(data.color, 0.22), 3.0)
	for mark: int in range(1, 13):
		var way: Vector2 = Vector2.from_angle(TAU * float(mark) / 12.0 - PI * 0.5)
		var struck: bool = mark <= hour
		var length: float = 46.0 if mark % 3 == 0 else 28.0
		draw_line(way * (radius - length), way * (radius - 6.0), Color(1.0, 0.9, 0.55, 0.95) if struck else Color(data.color, 0.25), 9.0 if struck else 5.0)
	if is_resting():
		draw_arc(Vector2.ZERO, body.radius + 34.0, -PI * 0.5, -PI * 0.5 + TAU * rest_left / stats.rest_time, 48, Color(1.0, 0.85, 0.35, 0.9), 6.0)
		return
	# The gold line closes when the hour strikes.
	var t: float = 1.0 - clampf(_hour_left / _hour_length, 0.0, 1.0)
	draw_arc(Vector2.ZERO, radius + 12.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(t, 0.01), 96, Color(1.0, 0.82, 0.3, 0.85), 8.0)
	if not is_nan(sweep_from):
		_draw_sector(sweep_from, Color(1.0, 0.2, 0.22, 0.14 + 0.2 * t))
		draw_line(Vector2.ZERO, Vector2.from_angle(sweep_from) * radius, Color(1.0, 0.35, 0.3, 0.9), 6.0)
	if _swept_left > 0.0:
		_draw_sector(_swept_from, Color(1.0, 0.9, 0.7, 0.6 * _swept_left / 0.3))
	for needle: Dictionary in _needles:
		var at: Vector2 = (needle.place as Vector2) - global_position
		draw_line(at, at + (needle.way as Vector2) * stats.needle_distance * 1.7, Color(1.0, 0.25, 0.25, 0.12 + 0.3 * t), 3.0)


## Midnight falls outside the dial: a night that hides the floor, darker with every
## step, with stars. The gold rim turns red and blinks while the ship is out.
func _draw_outside() -> void:
	for step: int in NIGHT.size():
		var last: bool = step == NIGHT.size() - 1
		_draw_band(dial_radius + NIGHT_STEP * float(step), OUTSIDE_WIDTH if last else NIGHT_STEP, NIGHT[step])
	_draw_stars()
	var out: bool = is_outside(ship_position())
	var rim := Color(1.0, 0.25, 0.25, 0.55 + 0.45 * sin(age * 22.0)) if out else Color(1.0, 0.82, 0.4, 0.9)
	for i: int in 60:
		var way: Vector2 = Vector2.from_angle(TAU * float(i) / 60.0)
		draw_line(way * (dial_radius + 22.0), way * (dial_radius + (74.0 if i % 5 == 0 else 48.0)), Color(rim, rim.a * 0.5), 5.0)
	draw_arc(Vector2.ZERO, dial_radius, 0.0, TAU, 128, rim, 6.0)


## Slices, not one thick arc: its two ends would overlap.
func _draw_band(radius: float, width: float, color: Color) -> void:
	for i: int in 64:
		var near: Vector2 = Vector2.from_angle(TAU * float(i) / 64.0)
		var next: Vector2 = Vector2.from_angle(TAU * float(i + 1) / 64.0)
		draw_colored_polygon(PackedVector2Array([near * radius, near * (radius + width), next * (radius + width), next * radius]), color)


## One star per cell of a grid fixed to the arena, only around the ship.
func _draw_stars() -> void:
	var center := Vector2i((ship_position() / STAR_CELL).floor())
	for x: int in range(center.x - 10, center.x + 11):
		for y: int in range(center.y - 7, center.y + 8):
			var seed_value: int = absi(hash(Vector2i(x, y)))
			var place: Vector2 = Vector2(x, y) * STAR_CELL + Vector2(seed_value % 83, (seed_value >> 8) % 83) - global_position
			if place.length() < dial_radius + NIGHT_STEP * float(NIGHT.size()):
				continue
			var glow: float = 0.45 + 0.4 * sin(age * 1.6 + float(seed_value % 63))
			var side: float = 4.0 if seed_value % 5 == 0 else 2.0
			draw_rect(Rect2(place.round(), Vector2(side, side)), Color(1.0, 0.93, 0.7, glow))


func _draw_sector(from: float, color: Color) -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	for i: int in 17:
		points.append(Vector2.from_angle(from + deg_to_rad(midnight_data().hand_degrees) * float(i) / 16.0) * dial_radius)
	draw_colored_polygon(points, color)
