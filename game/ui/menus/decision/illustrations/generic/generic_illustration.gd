extends DecisionIllustration
## Placeholder for events without their own illustration: an unknown signal on
## a radar, with a big neon question mark.

var _blips: PackedVector2Array = PackedVector2Array()


func _build() -> void:
	for i: int in 5:
		_blips.append(Vector2(rng.randf_range(0.0, TAU), rng.randf_range(90.0, 300.0)))
	var dust: CPUParticles2D = add_particles(back_stage, Vector2.ZERO, 40, 6.0, Color(accent, 0.6))
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 380.0
	dust.direction = Vector2.UP
	dust.spread = 180.0
	dust.initial_velocity_min = 4.0
	dust.initial_velocity_max = 14.0


func _draw_scene() -> void:
	var sweep: float = fposmod(time * 1.4, TAU)
	var dim := Color(accent, 0.28)
	for r: float in [110.0, 210.0, 310.0]:
		glow_line(arc_points(Vector2.ZERO, r, r), dim, 2.0)
	glow_line(PackedVector2Array([Vector2(-340.0, 0.0), Vector2(340.0, 0.0)]), Color(accent, 0.15), 1.5)
	glow_line(PackedVector2Array([Vector2(0.0, -340.0), Vector2(0.0, 340.0)]), Color(accent, 0.15), 1.5)
	# Sweep: a fading wedge behind the line.
	for i: int in 24:
		var angle: float = sweep - float(i) * 0.03
		draw_line(Vector2.ZERO, Vector2.from_angle(angle) * 320.0, Color(accent, 0.18 * (1.0 - float(i) / 24.0)), 10.0)
	glow_line(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(sweep) * 320.0]), accent, 2.5)
	for blip: Vector2 in _blips:
		var since: float = fposmod(sweep - blip.x, TAU)
		var alpha: float = clampf(1.0 - since / 2.5, 0.0, 1.0)
		if alpha > 0.0:
			glow_dot(Vector2.from_angle(blip.x) * blip.y, 5.0, Color(accent, alpha))
	# The question mark, with a little glitch.
	var shake: float = 6.0 if flicker(1.0, 3.0) > 0.85 else 0.0
	var pulse: float = 0.75 + 0.25 * sin(time * 2.0) + reaction * 0.5
	text(Vector2(shake, 90.0), "?", 260, Color(accent.lerp(Color.WHITE, 0.2), pulse))
	text(Vector2(0.0, 380.0), "SEÑAL DESCONOCIDA", 26, Color(accent, 0.5 + 0.3 * sin(time * 4.0)))
