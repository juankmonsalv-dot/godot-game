extends DecisionIllustration
## Black market: a violet cargo ship glides in and docks, its bay open. The
## android with a painted smile stands in the doorway; a crate with a glowing
## item floats in front, with supplies drifting around.

const HULL_SHAPE: PackedVector2Array = [
	Vector2(-300, -70), Vector2(110, -90), Vector2(210, -55), Vector2(250, 0),
	Vector2(210, 55), Vector2(110, 90), Vector2(-300, 70), Vector2(-340, 30), Vector2(-340, -30)]
const BRIDGE_SHAPE: PackedVector2Array = [
	Vector2(-90, -84), Vector2(30, -88), Vector2(50, -128), Vector2(-70, -128)]
const FIN_SHAPE: PackedVector2Array = [
	Vector2(-250, 66), Vector2(-150, 70), Vector2(-210, 130), Vector2(-280, 130)]

## Floating supplies: position, size, spin speed.
var _crates: Array[Vector4] = []
var _sparkles: CPUParticles2D


func _build() -> void:
	for data: Vector4 in [Vector4(-260, 190, 26, 0.4), Vector4(-120, 250, 20, -0.6),
			Vector4(260, 170, 22, 0.5), Vector4(-330, -190, 18, -0.3), Vector4(190, -230, 24, 0.35)]:
		_crates.append(data)
	_sparkles = add_particles(front_stage, Vector2(70, 185), 30, 1.6, gold)
	_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_sparkles.emission_sphere_radius = 22.0
	_sparkles.direction = Vector2.UP
	_sparkles.spread = 35.0
	_sparkles.initial_velocity_min = 30.0
	_sparkles.initial_velocity_max = 70.0


func _on_react(_choice_index: int) -> void:
	_sparkles.restart()


func _draw_scene() -> void:
	var arrive: float = intro(0.0, 1.8)
	var ship_pos := Vector2(lerpf(-900.0, 20.0, arrive), -60.0 + sin(time * 0.8) * 8.0)
	var tilt: float = sin(time * 0.5) * 0.02 + (1.0 - arrive) * 0.08
	_draw_tractor_beams(ship_pos, arrive)
	push(ship_pos, tilt, Vector2(0.85, 0.85))
	_draw_ship(arrive)
	pop()
	for crate: Vector4 in _crates:
		var bob: float = sin(time * 0.9 + crate.x) * 10.0
		_draw_crate(Vector2(crate.x, crate.y + bob), crate.z, time * crate.w, Color(accent, 0.75), false)
	var box_pos := Vector2(70.0, 240.0 + sin(time * 1.1) * 8.0)
	_draw_crate(box_pos, 70.0, sin(time * 0.6) * 0.15, accent, true)


func _draw_tractor_beams(ship_pos: Vector2, arrive: float) -> void:
	if arrive < 0.95:
		return
	for side: float in [-1.0, 1.0]:
		var from: Vector2 = ship_pos + Vector2(212.0, 19.0 * side)
		var to := Vector2(440.0, -60.0 + 70.0 * side)
		var dashes: int = 9
		for i: int in dashes:
			var t0: float = fposmod(float(i) / dashes - time * 0.35, 1.0)
			var t1: float = minf(t0 + 0.05, 1.0)
			draw_line(from.lerp(to, t0), from.lerp(to, t1), Color(primary, 0.7), 3.0)
		draw_line(from, to, Color(primary, 0.12), 14.0)


func _draw_ship(arrive: float) -> void:
	# Engine flames (long while arriving, idle once docked).
	var thrust: float = lerpf(1.0, 0.35, arrive) + 0.1 * flicker(2.0, 20.0)
	for y: float in [-35.0, 35.0]:
		var flame := PackedVector2Array([Vector2(-345, y - 14), Vector2(-345 - 170.0 * thrust, y), Vector2(-345, y + 14)])
		draw_colored_polygon(flame, Color(accent, 0.25))
		glow_line(flame, Color(accent.lerp(Color.WHITE, 0.4), 0.8), 2.0, true)
	neon_shape(FIN_SHAPE, Color(accent, 0.7), 2.5)
	var fin_top := FIN_SHAPE.duplicate()
	for i: int in fin_top.size():
		fin_top[i].y = -fin_top[i].y
	neon_shape(fin_top, Color(accent, 0.7), 2.5)
	neon_shape(HULL_SHAPE, accent, 3.5)
	neon_shape(BRIDGE_SHAPE, accent, 2.5)
	for i: int in 4:
		draw_rect(Rect2(-58.0 + i * 22.0, -116.0, 14.0, 8.0), Color(primary, 0.6 + 0.4 * sin(time * 2.0 + i)))
	# Panel seams.
	for x: float in [-220.0, -150.0, 90.0, 160.0]:
		draw_line(Vector2(x, -76.0), Vector2(x, 76.0), Color(accent, 0.25), 2.0)
	# Chasing violet lights along the hull.
	for row: float in [-52.0, 52.0]:
		for i: int in 16:
			var on: bool = fposmod(float(i) - time * 7.0, 8.0) < 1.6
			glow_dot(Vector2(-280.0 + i * 28.0, row), 3.0, Color(secondary if on else accent, 1.0 if on else 0.35))
	# Open cargo bay with warm light and the android in the door.
	var bay := Rect2(-60.0, -40.0, 120.0, 80.0)
	draw_polygon(PackedVector2Array([bay.position, bay.position + Vector2(bay.size.x, 0), bay.end, bay.position + Vector2(0, bay.size.y)]),
			PackedColorArray([Color(accent, 0.45), Color(accent, 0.45), Color(gold, 0.25), Color(gold, 0.25)]))
	glow_line(PackedVector2Array([bay.position, bay.position + Vector2(bay.size.x, 0), bay.end, bay.position + Vector2(0, bay.size.y)]), accent, 2.5, true)
	var ramp_open: float = intro(1.6, 0.8)
	var ramp_end: Vector2 = Vector2(60.0, 40.0) + Vector2(0.0, -80.0).rotated(-PI * 0.5 * ramp_open)
	glow_line(PackedVector2Array([Vector2(60.0, 40.0), ramp_end]), accent, 3.0)
	_draw_android(Vector2(0.0, 6.0), ramp_open)


func _draw_android(pos: Vector2, visible_amount: float) -> void:
	if visible_amount <= 0.0:
		return
	var c := Color(secondary, visible_amount)
	var body := PackedVector2Array([pos + Vector2(-16, -2), pos + Vector2(16, -2), pos + Vector2(22, 34), pos + Vector2(-22, 34)])
	neon_shape(body, c, 2.0, ink)
	draw_circle(pos + Vector2(0, -16), 13.0, ink)
	glow_arc(pos + Vector2(0, -16), 13.0, 0.0, TAU, c, 2.0)
	glow_dot(pos + Vector2(-5, -19), 1.8, Color(primary, visible_amount))
	glow_dot(pos + Vector2(5, -19), 1.8, Color(primary, visible_amount))
	glow_arc(pos + Vector2(0, -16), 7.0, 0.35, PI - 0.35, Color(gold, visible_amount), 1.6)
	# Waving arm.
	var wave: float = sin(time * 4.0) * 0.4
	var shoulder: Vector2 = pos + Vector2(16, 2)
	glow_line(PackedVector2Array([shoulder, shoulder + Vector2(18, -6).rotated(wave - 0.6)]), c, 2.0)


func _draw_crate(pos: Vector2, size: float, turn: float, color: Color, open: bool) -> void:
	push(pos, turn)
	var half: float = size * 0.5
	var box := PackedVector2Array([Vector2(-half, -half * 0.7), Vector2(half, -half * 0.7), Vector2(half, half * 0.7), Vector2(-half, half * 0.7)])
	neon_shape(box, color, 2.5 if open else 2.0)
	draw_line(Vector2(-half, 0.0), Vector2(half, 0.0), Color(color, 0.4), 2.0)
	if open:
		# Lid tilted back and the item glowing above.
		var lid := PackedVector2Array([Vector2(-half, -half * 0.7), Vector2(half, -half * 0.7), Vector2(half - 6, -half * 1.3), Vector2(-half - 6, -half * 1.3)])
		neon_shape(lid, color, 2.0)
		var glow_amount: float = 0.8 + 0.2 * sin(time * 3.0) + reaction
		var item_y: float = -half * 1.6 + sin(time * 2.0) * 4.0
		for i: int in 8:
			var ray_angle: float = time * 0.6 + i * TAU / 8.0
			draw_line(Vector2(0, item_y), Vector2(0, item_y) + Vector2.from_angle(ray_angle) * (40.0 + 10.0 * sin(time * 3.0 + i)), Color(gold, 0.18 * glow_amount), 4.0)
		var gem := PackedVector2Array([Vector2(0, item_y - 18), Vector2(13, item_y), Vector2(0, item_y + 18), Vector2(-13, item_y)])
		neon_shape(gem, Color(gold, minf(glow_amount, 1.0)), 2.5, Color(gold, 0.35))
	pop()
