extends DecisionIllustration
## Drifting pod: a frosted escape pod spins slowly, its seal blinking green.
## Behind the frosted window a shadow moves... or it is just a reflection.

const LENGTH: float = 330.0
const RADIUS: float = 95.0
const WINDOW: Vector2 = Vector2(70.0, 0.0)

var _hull_shape: PackedVector2Array = PackedVector2Array()
## Ice spikes along the hull: base point, outward normal, length.
var _frost: Array[Vector4] = []


func _build() -> void:
	var half: float = LENGTH * 0.5 - RADIUS
	_hull_shape = arc_points(Vector2(half, 0.0), RADIUS, RADIUS, -PI * 0.5, PI * 0.5, 0.0, 20)
	_hull_shape.append_array(arc_points(Vector2(-half, 0.0), RADIUS, RADIUS, PI * 0.5, PI * 1.5, 0.0, 20))
	for i: int in _hull_shape.size():
		if rng.randf() < 0.55:
			var p: Vector2 = _hull_shape[i]
			var normal: Vector2 = (p - Vector2(clampf(p.x, -half, half), 0.0)).normalized()
			_frost.append(Vector4(p.x, p.y, normal.angle() + rng.randf_range(-0.5, 0.5), rng.randf_range(8.0, 22.0)))
	var snow: CPUParticles2D = add_particles(front_stage, Vector2(-500.0, 0.0), 50, 9.0, Color(0.85, 0.95, 1.0, 0.8))
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(10.0, 450.0)
	snow.direction = Vector2(1.0, 0.15)
	snow.spread = 10.0
	snow.initial_velocity_min = 60.0
	snow.initial_velocity_max = 130.0
	snow.scale_amount_min = 0.08
	snow.scale_amount_max = 0.25
	var vent: CPUParticles2D = add_particles(back_stage, Vector2.ZERO, 30, 3.0, Color(primary, 0.5))
	vent.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	vent.emission_sphere_radius = 160.0
	vent.spread = 180.0
	vent.initial_velocity_min = 8.0
	vent.initial_velocity_max = 25.0


func _draw_scene() -> void:
	var pos := Vector2(sin(time * 0.3) * 20.0, sin(time * 0.45) * 14.0)
	var spin: float = time * 0.12 - 0.35
	push(pos, spin, Vector2(1.45, 1.45))
	var ice: Color = Color(0.75, 0.95, 1.0)
	neon_shape(_hull_shape, Color(accent, 0.9), 3.5, Color(0.04, 0.07, 0.12))
	# Plating, struts and a dead thruster.
	for x: float in [-60.0, 0.0, 130.0]:
		draw_line(Vector2(x, -RADIUS + 6.0), Vector2(x, RADIUS - 6.0), Color(accent, 0.25), 2.0)
	neon_shape(PackedVector2Array([Vector2(-LENGTH * 0.5 + 4, -28), Vector2(-LENGTH * 0.5 - 30, -40), Vector2(-LENGTH * 0.5 - 30, 40), Vector2(-LENGTH * 0.5 + 4, 28)]), Color(accent, 0.6), 2.0)
	for spike: Vector4 in _frost:
		var base := Vector2(spike.x, spike.y)
		var tip: Vector2 = base + Vector2.from_angle(spike.z) * spike.w
		draw_line(base, tip, Color(ice, 0.75), 2.0)
		draw_line(base + (tip - base) * 0.5, base + (tip - base).rotated(0.6) * 0.8, Color(ice, 0.45), 1.5)
	_draw_window()
	# Seal light: blinks green.
	var on: bool = fposmod(time, 1.2) < 0.6
	glow_dot(Vector2(-70.0, -RADIUS + 22.0), 6.0, Color(heal, 1.0 if on else 0.2))
	text(Vector2(-70.0, RADIUS - 26.0), "SOS", 22, Color(danger, 0.5 + 0.5 * sin(time * 2.0)), HORIZONTAL_ALIGNMENT_CENTER, 120.0)
	pop()


func _draw_window() -> void:
	var r: float = 48.0
	draw_circle(WINDOW, r, Color(0.02, 0.05, 0.09))
	# The shape inside: shows up now and then, slides across.
	var seen: float = clampf(sin(time * 0.7) * 2.0 - 0.6, 0.0, 1.0) + reaction
	if seen > 0.0:
		var x: float = sin(time * 0.35) * 18.0
		var c := Color(heal, 0.35 * minf(seen, 1.0))
		draw_circle(WINDOW + Vector2(x, -6.0), 14.0, c)
		draw_colored_polygon(PackedVector2Array([WINDOW + Vector2(x - 22, 40), WINDOW + Vector2(x - 14, 8), WINDOW + Vector2(x + 14, 8), WINDOW + Vector2(x + 22, 40)]), c)
		glow_dot(WINDOW + Vector2(x - 5, -8), 2.0, Color(heal, 0.8 * minf(seen, 1.0)))
		glow_dot(WINDOW + Vector2(x + 5, -8), 2.0, Color(heal, 0.8 * minf(seen, 1.0)))
	# Frost on the glass and a moving reflection.
	draw_circle(WINDOW, r, Color(0.8, 0.95, 1.0, 0.12))
	var shine: float = fposmod(time * 0.4, 2.0) * 2.0 * r - r * 1.5
	if absf(shine) < r * 0.5:
		draw_line(WINDOW + Vector2(shine - 14.0, -r * 0.6), WINDOW + Vector2(shine + 14.0, r * 0.6), Color(1, 1, 1, 0.2), 9.0)
	glow_line(arc_points(WINDOW, r, r), Color(0.75, 0.95, 1.0), 3.0)
	glow_line(arc_points(WINDOW, r + 10.0, r + 10.0), Color(accent, 0.5), 2.0)
