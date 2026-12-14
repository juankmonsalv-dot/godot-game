extends DecisionIllustration
## Back-alley clinic: an unregistered dock with a flickering green cross, a
## surgery lamp, two robotic arms at work and the medic with a glowing
## implant eye. Cables sway; sparks fly from the tools.

const MEDIC: Vector2 = Vector2(150.0, 150.0)
const TABLE_Y: float = 230.0

var _sparks: Array[CPUParticles2D] = []


func _build() -> void:
	for i: int in 2:
		var sparks: CPUParticles2D = add_particles(front_stage, Vector2.ZERO, 14, 0.5, Color(heal.lerp(Color.WHITE, 0.4), 1.0))
		sparks.direction = Vector2.DOWN
		sparks.spread = 60.0
		sparks.initial_velocity_min = 80.0
		sparks.initial_velocity_max = 200.0
		sparks.gravity = Vector2(0.0, 500.0)
		sparks.scale_amount_min = 0.08
		sparks.scale_amount_max = 0.18
		_sparks.append(sparks)
	var steam: CPUParticles2D = add_particles(back_stage, Vector2(-300.0, 380.0), 20, 4.0, Color(primary, 0.25))
	steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	steam.emission_rect_extents = Vector2(40.0, 5.0)
	steam.direction = Vector2.UP
	steam.spread = 20.0
	steam.initial_velocity_min = 20.0
	steam.initial_velocity_max = 50.0
	steam.scale_amount_min = 0.8
	steam.scale_amount_max = 1.6


func _draw_scene() -> void:
	_draw_dock()
	_draw_cables()
	# Lamp and its light on the table.
	var lamp := Vector2(-60.0, -200.0)
	light_cone(lamp, Vector2(-260.0, TABLE_Y), Vector2(140.0, TABLE_Y), Color(heal, 0.22))
	neon_shape(PackedVector2Array([lamp + Vector2(-50, 0), lamp + Vector2(-30, -26), lamp + Vector2(30, -26), lamp + Vector2(50, 0)]), heal, 2.5)
	draw_line(lamp + Vector2(0, -26), Vector2(-60.0, -450.0), Color(heal, 0.4), 3.0)
	# Operating table.
	neon_shape(PackedVector2Array([Vector2(-280, TABLE_Y), Vector2(100, TABLE_Y), Vector2(80, TABLE_Y + 24), Vector2(-260, TABLE_Y + 24)]), primary, 2.5)
	glow_line(PackedVector2Array([Vector2(-200, TABLE_Y + 24), Vector2(-200, TABLE_Y + 120)]), Color(primary, 0.6), 2.5)
	glow_line(PackedVector2Array([Vector2(20, TABLE_Y + 24), Vector2(20, TABLE_Y + 120)]), Color(primary, 0.6), 2.5)
	_draw_arm(Vector2(-150.0, -300.0), 0, 0.0)
	_draw_arm(Vector2(40.0, -300.0), 1, 2.0)
	_draw_cross(Vector2(-285.0, -300.0))
	_draw_medic(MEDIC)
	_draw_heart_monitor(Vector2(-180.0, 360.0))


func _draw_dock() -> void:
	var c := Color(primary, 0.25)
	var frame := PackedVector2Array([Vector2(-400, -420), Vector2(400, -420), Vector2(400, 420), Vector2(-400, 420)])
	glow_line(frame, c, 2.0, true)
	for x: float in [-400.0, 400.0]:
		for i: int in 8:
			var y: float = -420.0 + i * 105.0
			draw_line(Vector2(x, y), Vector2(x - sign(x) * 40.0, y + 52.0), c, 2.0)
			draw_line(Vector2(x - sign(x) * 40.0, y + 52.0), Vector2(x, y + 105.0), c, 2.0)
	draw_line(Vector2(-360, -420), Vector2(-360, 420), c, 2.0)
	draw_line(Vector2(360, -420), Vector2(360, 420), c, 2.0)


func _draw_cables() -> void:
	for i: int in 4:
		var from := Vector2(-300.0 + i * 160.0, -420.0)
		var to := Vector2(-220.0 + i * 150.0, -420.0)
		var sag: float = 120.0 + i * 30.0 + sin(time * 0.8 + i) * 12.0
		var points := PackedVector2Array()
		for k: int in 17:
			var t: float = k / 16.0
			points.append(from.lerp(to, t) + Vector2(0.0, sin(t * PI) * sag))
		draw_polyline(points, Color(accent if i % 2 == 0 else secondary, 0.35), 3.0, true)


func _draw_cross(pos: Vector2) -> void:
	var on: bool = flicker(2.0, 5.0) < 0.85
	var c := Color(heal, 1.0 if on else 0.2)
	var a: float = 22.0
	var b: float = 62.0
	var cross := PackedVector2Array([
		Vector2(-a, -b), Vector2(a, -b), Vector2(a, -a), Vector2(b, -a), Vector2(b, a), Vector2(a, a),
		Vector2(a, b), Vector2(-a, b), Vector2(-a, a), Vector2(-b, a), Vector2(-b, -a), Vector2(-a, -a)])
	for i: int in cross.size():
		cross[i] = pos + cross[i]
	if on:
		draw_circle(pos, 110.0, Color(heal, 0.06))
	neon_shape(cross, c, 3.5, Color(heal, 0.15 if on else 0.03))
	text(pos + Vector2(0.0, 105.0), "CLÍNICA", 24, Color(heal, 0.85 if on else 0.3), HORIZONTAL_ALIGNMENT_CENTER, 200.0)


## Three-joint arm hanging from `base`, swaying; the tool tip sparks.
func _draw_arm(base: Vector2, index: int, phase: float) -> void:
	var a1: float = PI * 0.5 + sin(time * 0.9 + phase) * 0.35
	var a2: float = a1 + 0.6 + sin(time * 1.3 + phase) * 0.4 * (1.0 if index == 0 else -1.0)
	var a3: float = a2 + 0.5 + sin(time * 2.1 + phase) * 0.3
	if index == 1:
		a2 = a1 - 0.6 + sin(time * 1.3 + phase) * 0.4
		a3 = a2 - 0.5 + sin(time * 2.1 + phase) * 0.3
	var j1: Vector2 = base + Vector2.from_angle(a1) * 170.0
	var j2: Vector2 = j1 + Vector2.from_angle(a2) * 150.0
	var tip: Vector2 = j2 + Vector2.from_angle(a3) * 70.0
	draw_polyline(PackedVector2Array([base, j1, j2, tip]), Color(ink, 0.9), 16.0, true)
	glow_line(PackedVector2Array([base, j1, j2, tip]), Color(primary, 0.8), 2.5)
	for joint: Vector2 in [base, j1, j2]:
		draw_circle(joint, 12.0, hull)
		glow_line(arc_points(joint, 12.0, 12.0), primary, 2.0)
	var working: float = 0.5 + 0.5 * sin(time * 7.0 + phase)
	glow_dot(tip, 4.0 + working * 3.0, Color(heal.lerp(Color.WHITE, 0.3), 0.5 + working * 0.5))
	_sparks[index].position = tip
	_sparks[index].emitting = working > 0.5


func _draw_medic(pos: Vector2) -> void:
	var c := Color(accent, 0.95)
	var coat := PackedVector2Array([pos + Vector2(-42, -40), pos + Vector2(42, -40), pos + Vector2(70, 170), pos + Vector2(-70, 170)])
	neon_shape(coat, c, 3.0, ink)
	draw_line(pos + Vector2(0, -40), pos + Vector2(0, 170), Color(accent, 0.4), 2.0)
	var head: Vector2 = pos + Vector2(0, -78)
	draw_circle(head, 34.0, ink)
	glow_line(arc_points(head, 34.0, 34.0), c, 3.0)
	# Hair / hood line.
	glow_line(arc_points(head, 40.0, 40.0, PI * 1.05, PI * 1.95), Color(accent, 0.6), 2.0)
	# Implant eye: pulses and throws a lens flare.
	var eye: Vector2 = head + Vector2(-12.0, -4.0)
	var pulse: float = 0.6 + 0.4 * sin(time * 2.5) + reaction
	glow_dot(eye, 5.0 + pulse * 2.0, Color(danger.lerp(gold, 0.3), 1.0))
	draw_line(eye - Vector2(30.0 * pulse, 0), eye + Vector2(30.0 * pulse, 0), Color(gold, 0.6), 1.5)
	draw_line(eye - Vector2(0, 14.0 * pulse), eye + Vector2(0, 14.0 * pulse), Color(gold, 0.4), 1.5)
	glow_dot(head + Vector2(12.0, -4.0), 2.0, Color(accent, 0.6))
	# Arm holding a syringe-gun.
	var hand: Vector2 = pos + Vector2(-70.0, 40.0 + sin(time * 1.2) * 6.0)
	glow_line(PackedVector2Array([pos + Vector2(-34, -20), pos + Vector2(-60, 20), hand]), c, 3.0)
	glow_line(PackedVector2Array([hand, hand + Vector2(-50, -14)]), heal, 4.0)
	glow_dot(hand + Vector2(-54, -15), 3.0, heal)


func _draw_heart_monitor(pos: Vector2) -> void:
	var box := PackedVector2Array([pos + Vector2(-110, -40), pos + Vector2(110, -40), pos + Vector2(110, 40), pos + Vector2(-110, 40)])
	neon_shape(box, Color(heal, 0.7), 2.0, Color(ink, 0.9))
	var points := PackedVector2Array()
	var head: float = fposmod(time * 0.8, 1.0)
	for k: int in 41:
		var t: float = k / 40.0
		var beat: float = fposmod(t * 2.0 - time * 1.6, 1.0)
		var y: float = 0.0
		if beat < 0.08:
			y = -sin(beat / 0.08 * PI) * 28.0
		elif beat < 0.14:
			y = sin((beat - 0.08) / 0.06 * PI) * 14.0
		points.append(pos + Vector2(-100.0 + t * 200.0, y))
	glow_line(points, heal, 2.0)
	glow_dot(pos + Vector2(-100.0 + head * 200.0, 0.0), 0.1, Color(heal, 0.0))
