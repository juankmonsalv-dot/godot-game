class_name EnemyDrawer
extends RefCounted
## How an Enemy looks: its pixel art, glowing core, variant marks, shields,
## warning lines and hazards (beams, fences, trails). Called from Enemy._draw,
## so every draw_* call goes to the enemy's canvas. State lives on the Enemy (`e`).

## Pieces a worn front guard cracks into.
const GUARD_PIECES: int = 6
## A resting deflector field blinks this long before it works again.
const DEFLECT_WARN_TIME: float = 0.6

## The enemy being drawn.
var e: Enemy


func _init(enemy: Enemy) -> void:
	e = enemy


func draw() -> void:
	var data: EnemyData = e.data
	if data == null:
		return
	var r: float = e._radius
	draw_hazards()
	e._tactics.draw_under()
	e._tricks.draw_under()
	draw_warnings(r)
	var alpha: float = 1.0
	if data.lifetime > 0.0 and e._life_left <= Enemy.MINE_WARN_TIME:
		alpha = 0.35 + 0.65 * absf(sin(e._age * 12.0))  # About to vanish.
	if e._is_ghost:
		alpha = 0.18
		if e._phase_timer <= Enemy.PHASE_WARN_TIME:
			alpha = 0.2 + 0.6 * absf(sin(e._age * 30.0))  # About to turn solid.
	elif data.cloak_alpha > 0.0 and not e._is_charging:
		# Cloaked: a faint shimmer; it fades back in after a shot.
		var shown: float = clampf(e._reveal_left / Enemy.CLOAK_REVEAL_TIME, 0.0, 1.0)
		alpha = lerpf(data.cloak_alpha * (0.7 + 0.3 * sin(e._age * 4.0)), 1.0, shown)
	e._art.draw(e, alpha, core_color())
	draw_new_looks(r)
	e._tactics.draw_over()
	e._tricks.draw_over()
	if e.affix != null:
		draw_affix(r)
	match data.look:
		EnemyData.Look.MAGNET:
			var spin: float = e._age * 3.0
			e.draw_arc(Vector2.ZERO, r * 1.6, spin, spin + PI * 0.6, 12, Color(e.accent_color, 0.6), 2.0)
			e.draw_arc(Vector2.ZERO, r * 1.6, spin + PI, spin + PI * 1.6, 12, Color(e.accent_color, 0.6), 2.0)
	if data.guard_degrees > 0.0 and (not data.rock_guard or e._is_guard_broken):
		draw_guard(r)
	if data.deflects():
		draw_deflect_field()
	if e._is_charging:  # Any shooter glows while it charges a shot.
		e.draw_arc(Vector2.ZERO, r * 1.35, 0.0, TAU, 24, ShipArt.glow(e.shot_color, e), 2.0)
	if e.is_marked:
		e.draw_arc(Vector2.ZERO, r * 1.8, 0.0, TAU, 24, Color(1.0, 0.85, 0.2), 3.0)
		e.draw_circle(Vector2.ZERO, r * 0.3, Color(1.0, 0.85, 0.2))
	if e.shield > 0 and e.shield_cap > 0:
		var fraction: float = clampf(float(e.shield) / float(e.shield_cap), 0.0, 1.0)
		e.draw_arc(Vector2.ZERO, r * 1.45, 0.0, TAU, 28, Color(0.5, 0.85, 1.0, 0.35 + 0.55 * fraction), 1.5 + 3.0 * fraction)


## The field that bends the ship's bullets: faint, turning dashes. While it
## rests only a trace is left; it blinks just before coming back.
func draw_deflect_field() -> void:
	var rest: float = e.get_deflect_rest_left()
	var alpha: float = 0.3
	if rest > DEFLECT_WARN_TIME:
		alpha = 0.05
	elif rest > 0.0:
		alpha = 0.05 + 0.25 * absf(sin(e._age * 20.0))
	var turn: float = -e.rotation + e._age * 0.8
	for i: int in 8:
		var start: float = turn + TAU * float(i) / 8.0
		e.draw_arc(Vector2.ZERO, e.data.deflect_radius, start, start + TAU / 16.0, 6, Color(e.accent_color, alpha), 2.0)
	e.draw_arc(Vector2.ZERO, e.data.deflect_inner_radius, 0.0, TAU, 32, Color(e.accent_color, alpha * 0.4), 1.0)


## Front guard: whole = one arc; worn = it cracks into pieces and turns orange;
## broken = a faint thin arc that grows until the guard is back.
func draw_guard(r: float) -> void:
	var guard: float = deg_to_rad(e.data.guard_degrees)
	if e._is_guard_broken:
		var grown: float = guard * (1.0 - clampf(e._guard_wait / e.data.guard_recharge_time, 0.0, 1.0))
		e.draw_arc(Vector2.ZERO, r * 1.4, -grown, grown, 16, Color(Enemy.GUARD_COLOR, 0.3), 1.5)
		return
	var left: float = e._abilities.guard_fraction()
	var flashing: bool = e._guard_flash > 0.0
	var color: Color = Color.WHITE if flashing else Color(Enemy.GUARD_BROKEN_COLOR.lerp(Enemy.GUARD_COLOR, left), 0.9)
	color = ShipArt.glow(color, e, 0.75)
	var width: float = 4.0 if flashing else 3.0
	if left >= 1.0:
		e.draw_arc(Vector2.ZERO, r * 1.4, -guard, guard, 16, color, width)
		return
	var piece: float = guard * 2.0 / GUARD_PIECES
	var gap: float = piece * (0.1 + 0.4 * (1.0 - left))
	for i: int in GUARD_PIECES:
		var start: float = -guard + piece * float(i)
		e.draw_arc(Vector2.ZERO, r * 1.4, start + gap * 0.5, start + piece - gap * 0.5, 5, color, width)


## Ring arcs (ringed stars) and the swallowed glow (living holes).
func draw_new_looks(r: float) -> void:
	var data: EnemyData = e.data
	if data.ring_guard_degrees > 0.0:
		var half: float = deg_to_rad(data.ring_guard_degrees)
		var start: float = e._abilities.ring_angle() - e.rotation
		var ring_color: Color = Color.WHITE if e._guard_flash > 0.0 else Color(e.accent_color, 0.9)
		for side: int in 2:
			var mid: float = start + PI * float(side)
			e.draw_arc(Vector2.ZERO, r * 1.5, mid - half, mid + half, 14, ShipArt.glow(ring_color, e, 0.75), 4.0)
	if data.swallows() and e._swallowed > 0:
		var fill: float = clampf(float(e._swallowed) / float(data.swallow_max), 0.0, 1.0)
		e.draw_circle(Vector2.ZERO, r * (0.2 + 0.3 * fill), Color(e.shot_color, 0.5 + 0.4 * fill))


## Colour of the glowing cores: it shows the state (charging, hot, linked).
## Transparent = the enemy's own colour.
func core_color() -> Color:
	var data: EnemyData = e.data
	match data.look:
		EnemyData.Look.TURRET:
			return Color.WHITE if e._is_charging else Color.TRANSPARENT
		EnemyData.Look.BOMB:
			return e.shot_color
		EnemyData.Look.MINE:
			var pulse: float = 0.5 + 0.5 * sin(e._age * (14.0 if e._life_left <= Enemy.MINE_WARN_TIME else 5.0))
			return e.accent_color.lerp(Color.WHITE, pulse)
		EnemyData.Look.MEDIC:
			return Color.WHITE
		EnemyData.Look.LINKER:
			return Color.WHITE if e._partner != null else e.accent_color.darkened(0.5)
		EnemyData.Look.POD:
			return e.shot_color if e._spawn_timer <= Enemy.SPAWN_WARN_TIME else e.accent_color.darkened(0.4)
	return Color.TRANSPARENT


## Variant marks (the sprite's outline is already in the variant's colour): sparks
## (Overcharged) or a hot core that pulses faster as it speeds up (Kamikaze).
func draw_affix(r: float) -> void:
	var affix: EnemyAffix = e.affix
	var age: float = e._age
	if affix.nature_immune:
		e.draw_arc(Vector2.ZERO, r * 1.35, 0.0, TAU, 24, Color(affix.aura_color, 0.8), 2.5)
		e.draw_arc(Vector2.ZERO, r * 1.2, age * 1.5, age * 1.5 + PI, 12, affix.aura_color, 2.0)
	elif affix.kamikaze:
		var pulse: float = 0.5 + 0.5 * sin(age * (8.0 + 16.0 * minf(e._kamikaze_time / affix.kamikaze_ramp_time, 1.0)))
		e.draw_circle(Vector2.ZERO, r * 0.4, affix.aura_color.lerp(Color.WHITE, pulse))
	elif affix.speed_multiplier > 1.0:
		var spark: float = fmod(age * 7.0, TAU)
		e.draw_arc(Vector2.ZERO, r * 1.3, spark, spark + 0.9, 6, affix.aura_color, 2.0)
		e.draw_arc(Vector2.ZERO, r * 1.3, spark + PI, spark + PI + 0.9, 6, affix.aura_color, 2.0)


## Beams, fences and trails: drawn in global coordinates, under everything.
func draw_hazards() -> void:
	var data: EnemyData = e.data
	if data.slow_radius > 0.0:
		var sway: float = 0.85 + 0.15 * sin(e._age * 2.0)
		e.draw_circle(Vector2.ZERO, data.slow_radius * sway, Color(e.accent_color, 0.07))
		e.draw_arc(Vector2.ZERO, data.slow_radius * sway, 0.0, TAU, 48, Color(e.accent_color, 0.3), 2.0)
	if not e._runes.is_empty():
		e.draw_set_transform_matrix(e.global_transform.affine_inverse())
		for i: int in e._runes.size():
			var fill: float = 1.0 - clampf(e._rune_times[i] / data.rune_delay, 0.0, 1.0)
			var spin: float = e._age * 2.0
			e.draw_circle(e._runes[i], data.rune_radius, Color(e.shot_color, 0.08 + 0.25 * fill))
			e.draw_arc(e._runes[i], data.rune_radius, 0.0, TAU, 40, Color(e.shot_color, 0.8), 2.5)
			e.draw_arc(e._runes[i], data.rune_radius * fill, 0.0, TAU, 32, Color(e.shot_color, 0.5), 1.5)
			for k: int in 6:
				var a: float = spin + TAU * float(k) / 6.0
				var p: Vector2 = e._runes[i] + Vector2.from_angle(a) * data.rune_radius * 0.75
				e.draw_arc(p, 6.0, a, a + PI * 1.3, 6, Color(e.shot_color, 0.9), 2.0)
		e.draw_set_transform_matrix(Transform2D.IDENTITY)
	if e._beam_left > 0.0:
		var flicker: float = 0.8 + 0.2 * sin(e._age * 40.0)
		e.draw_line(Vector2(e._radius, 0.0), Vector2(data.beam_length, 0.0), Color(e.shot_color, 0.45 * flicker), data.beam_width * 1.8)
		e.draw_line(Vector2(e._radius, 0.0), Vector2(data.beam_length, 0.0), Color(1.0, 1.0, 1.0, 0.9 * flicker), data.beam_width * 0.4)
		if data.beam_both_ends:
			e.draw_line(Vector2(-e._radius, 0.0), Vector2(-data.beam_length, 0.0), Color(e.shot_color, 0.45 * flicker), data.beam_width * 1.8)
			e.draw_line(Vector2(-e._radius, 0.0), Vector2(-data.beam_length, 0.0), Color(1.0, 1.0, 1.0, 0.9 * flicker), data.beam_width * 0.4)
	if e._partner != null and e.get_instance_id() < e._partner.get_instance_id():
		var end: Vector2 = e.to_local(e._partner.global_position)
		var pulse: float = 0.6 + 0.4 * sin(e._age * 10.0)
		e.draw_line(Vector2.ZERO, end, Color(e.accent_color, 0.35 * pulse), Enemy.LINK_WIDTH * 2.5)
		e.draw_line(Vector2.ZERO, end, Color(1.0, 1.0, 1.0, 0.8 * pulse), Enemy.LINK_WIDTH * 0.5)
	if e._trail_points.size() >= 2:
		e.draw_set_transform_matrix(e.global_transform.affine_inverse())
		var points: PackedVector2Array = e._trail_points.duplicate()
		points.append(e.global_position)
		e.draw_polyline(points, Color(e.accent_color, 0.35), Enemy.TRAIL_WIDTH * 2.0)
		e.draw_polyline(points, Color(e.accent_color.lightened(0.5), 0.9), Enemy.TRAIL_WIDTH * 0.5)
		e.draw_set_transform_matrix(Transform2D.IDENTITY)


## Lines and circles that warn about the next move. Drawn under the body.
func draw_warnings(r: float) -> void:
	var data: EnemyData = e.data
	if data.behavior == EnemyData.Behavior.DASH and e._dash_state == Enemy.DashState.WINDUP:
		var fill: float = 1.0 - clampf(e._dash_timer / maxf(data.dash_windup, 0.001), 0.0, 1.0)
		var warn: Color = e.accent_color
		warn.a = 0.15 + 0.45 * fill
		# Rotation is locked on the charge direction: forward is +x.
		if data.rail_look:
			for side: float in [-1.0, 1.0]:
				e.draw_line(Vector2(r, r * 0.7 * side), Vector2(data.dash_distance, r * 0.7 * side), Color(warn, 0.9), 3.0)
			for i: int in int(data.dash_distance * fill / 34.0):
				var x: float = r + 34.0 * float(i)
				e.draw_line(Vector2(x, -r), Vector2(x, r), Color(warn, 0.7), 4.0)
			return
		e.draw_line(Vector2(r, 0.0), Vector2(data.dash_distance, 0.0), warn, r * 1.6)
	if data.aim_line and e._is_charging:
		var line: Color = e.shot_color
		line.a = 0.7
		var length: float = data.beam_length if data.has_beam() else data.fire_range
		e.draw_line(Vector2(r, 0.0), Vector2(length, 0.0), line, 1.5)
		if data.beam_both_ends:
			e.draw_line(Vector2(-r, 0.0), Vector2(-length, 0.0), line, 1.5)
	if data.boosts_allies() and e._is_charging and is_instance_valid(e._target):
		# Dish antenna: a beam on the target that thickens until it completes.
		var fill: float = 1.0 - clampf(e._fire_cooldown / maxf(data.fire_windup, 0.001), 0.0, 1.0)
		var reach: float = e.global_position.distance_to(e._target.global_position)
		e.draw_line(Vector2(r, 0.0), Vector2(reach, 0.0), Color(e.shot_color, 0.25 + 0.5 * fill), 1.0 + 4.0 * fill)
	if e._boost_flash > 0.0:
		var boost_color := Color(e.shot_color, 0.7 * e._boost_flash / Enemy.BOOST_FLASH_TIME)
		e.draw_arc(Vector2.ZERO, data.boost_radius, 0.0, TAU, 48, boost_color, 3.0)
	if e._fire_boost_left > 0.0:
		var spin: float = e._age * 6.0
		e.draw_arc(Vector2.ZERO, r * 1.5, spin, spin + PI * 0.5, 8, Color(e.shot_color, 0.85), 2.0)
		e.draw_arc(Vector2.ZERO, r * 1.5, spin + PI, spin + PI * 1.5, 8, Color(e.shot_color, 0.85), 2.0)
	if e._is_blink_marked:
		var local: Vector2 = (e._blink_destination - e.global_position).rotated(-e.rotation)
		e.draw_arc(local, r * 1.6, 0.0, TAU, 24, e.accent_color, 2.5)
		e.draw_circle(local, r * 0.5, Color(e.accent_color, 0.4))
		e.draw_circle(Vector2.ZERO, r * 1.3, Color(e.accent_color, 0.25))
	if e._heal_flash > 0.0:
		var heal_color := Color(0.4, 1.0, 0.6, 0.6 * e._heal_flash / Enemy.HEAL_FLASH_TIME)
		e.draw_arc(Vector2.ZERO, data.heal_radius, 0.0, TAU, 48, heal_color, 3.0)
