extends DecisionIllustration
## Void altar: a black monolith floats in front of a swirling void (a small
## black hole with spiral arms) that pulls in the dust around it. A ring of
## violet light turns around the monolith and runes glow on its face.

const VOID_CENTER: Vector2 = Vector2(0.0, -60.0)
const MONOLITH_SIZE: Vector2 = Vector2(110.0, 330.0)
const ARMS: int = 5

var _runes: Array[Vector4] = []


func _build() -> void:
	for i: int in 12:
		var y: float = -MONOLITH_SIZE.y * 0.4 + i * MONOLITH_SIZE.y * 0.068
		_runes.append(Vector4(rng.randf_range(-30.0, 10.0), y, rng.randf_range(12.0, 30.0), rng.randf() * TAU))
	var pull: CPUParticles2D = add_particles(back_stage, VOID_CENTER, 90, 3.0, Color(accent.lerp(Color.WHITE, 0.3), 0.9))
	var ring := PackedVector2Array()
	for i: int in 64:
		ring.append(Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(250.0, 400.0))
	pull.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	pull.emission_points = ring
	pull.spread = 0.0
	pull.initial_velocity_min = 0.0
	pull.initial_velocity_max = 0.0
	pull.radial_accel_min = -180.0
	pull.radial_accel_max = -120.0
	pull.orbit_velocity_min = 0.08
	pull.orbit_velocity_max = 0.14
	pull.scale_amount_min = 0.1
	pull.scale_amount_max = 0.3


func _draw_scene() -> void:
	_draw_void()
	var bob: float = sin(time * 0.9) * 12.0
	var monolith_center := Vector2(0.0, 40.0 + bob)
	var ring_center: Vector2 = monolith_center + Vector2(0.0, 20.0)
	_draw_ring(ring_center, PI, TAU, 0.4)
	_draw_monolith(monolith_center)
	_draw_ring(ring_center, 0.0, PI, 1.0)
	var whisper: float = clampf(sin(time * 0.5) * 1.5, 0.0, 1.0)
	text(Vector2(0.0, 380.0), "OFRECE... Y RECIBE", 24, Color(accent.lerp(Color.WHITE, 0.3), 0.6 * whisper))


func _draw_void() -> void:
	var swirl: float = time * 0.5
	var pulse: float = 1.0 + reaction * 0.3
	draw_circle(VOID_CENTER, 360.0, Color(accent, 0.04))
	draw_circle(VOID_CENTER, 230.0, Color(accent, 0.06))
	for arm: int in ARMS:
		var points := PackedVector2Array()
		var steps: int = 40
		for k: int in steps:
			var t: float = float(k) / float(steps - 1)
			var r: float = lerpf(80.0, 380.0, t)
			var angle: float = arm * TAU / ARMS + t * 3.2 - swirl
			points.append(VOID_CENTER + Vector2.from_angle(angle) * r * Vector2(1.0, 0.82))
		for k: int in steps - 1:
			var fade: float = 1.0 - float(k) / steps
			draw_line(points[k], points[k + 1], Color(accent, 0.55 * fade * pulse), 3.0 + 9.0 * fade, true)
			draw_line(points[k], points[k + 1], Color(accent.lerp(Color.WHITE, 0.4), 0.6 * fade), 1.5, true)
	# Event horizon and photon ring.
	draw_circle(VOID_CENTER, 92.0, Color(accent, 0.25))
	draw_circle(VOID_CENTER, 78.0, Color(0, 0, 0, 1))
	glow_line(arc_points(VOID_CENTER, 82.0 * pulse, 82.0 * pulse), accent.lerp(Color.WHITE, 0.4), 3.0)


func _draw_monolith(center: Vector2) -> void:
	var half: Vector2 = MONOLITH_SIZE * 0.5
	var shape := PackedVector2Array([center + Vector2(-half.x, -half.y), center + Vector2(half.x * 0.85, -half.y - 10.0),
			center + Vector2(half.x, half.y), center + Vector2(-half.x * 0.9, half.y + 6.0)])
	draw_colored_polygon(shape, Color(0.0, 0.0, 0.01))
	glow_line(shape, Color(accent, 0.55), 2.0, true)
	# Lit edge on the side facing the void.
	glow_line(PackedVector2Array([shape[0], shape[1]]), Color(accent.lerp(Color.WHITE, 0.3), 0.9), 2.5)
	for rune: Vector4 in _runes:
		var glow_amount: float = clampf(sin(time * 1.3 + rune.w) * 1.5 + reaction, 0.0, 1.0)
		if glow_amount <= 0.0:
			continue
		var p: Vector2 = center + Vector2(rune.x, rune.y)
		var c := Color(accent.lerp(Color.WHITE, 0.2), glow_amount)
		glow_line(PackedVector2Array([p, p + Vector2(rune.z, 0.0), p + Vector2(rune.z * 0.6, 8.0)]), c, 1.6)


func _draw_ring(center: Vector2, from: float, to: float, strength: float) -> void:
	var tilt: float = 0.12
	glow_line(arc_points(center, 190.0, 46.0, from, to, tilt, 40), Color(accent, 0.8 * strength), 4.0)
	for i: int in 18:
		var angle: float = fposmod(i * TAU / 18.0 + time * 0.7, TAU)
		if angle < from or angle >= to:
			continue
		var a2: float = minf(angle + 0.12, to)
		glow_line(arc_points(center, 205.0, 54.0, angle, a2, tilt, 4), Color(accent.lerp(Color.WHITE, 0.4), strength), 2.5)
