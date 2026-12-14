extends DecisionIllustration
## Ship graveyard: gutted hulls drift at different depths with orange-lit
## broken edges. In front, a cruiser split in two with cables hanging between
## the halves; guardian drones sleep, their red eyes blinking.

## Distant wrecks: position, depth (0.3-1), turn, turn speed.
var _wrecks: Array[Vector4] = []
var _wreck_shapes: Array[PackedVector2Array] = []
## Drones: position, phase.
var _drones: Array[Vector3] = [Vector3(-280, -230, 0.0), Vector3(250, -280, 1.7), Vector3(300, 250, 3.1), Vector3(-320, 300, 4.4)]


func _build() -> void:
	for i: int in 9:
		_wrecks.append(Vector4(rng.randf_range(-450, 450), rng.randf_range(-420, 420), rng.randf_range(0.3, 0.7), rng.randf() * TAU))
		_wreck_shapes.append(_broken_hull(rng.randf_range(90, 170), rng.randf_range(30, 60)))
	_wrecks.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z < b.z)
	var dust: CPUParticles2D = add_particles(back_stage, Vector2(500, 0), 40, 12.0, Color(accent, 0.5))
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(10.0, 450.0)
	dust.direction = Vector2.LEFT
	dust.spread = 8.0
	dust.initial_velocity_min = 30.0
	dust.initial_velocity_max = 80.0
	var sparks: CPUParticles2D = add_particles(front_stage, Vector2(-15.0, 40.0), 24, 0.9, Color(gold.lerp(Color.WHITE, 0.3), 1.0))
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(8.0, 70.0)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 40.0
	sparks.initial_velocity_max = 140.0
	sparks.scale_amount_min = 0.06
	sparks.scale_amount_max = 0.15


func _draw_scene() -> void:
	for i: int in _wrecks.size():
		var wreck: Vector4 = _wrecks[i]
		var depth: float = wreck.z
		var x: float = fposmod(wreck.x + 450.0 - time * 12.0 * depth, 1000.0) - 500.0
		push(Vector2(x, wreck.y), wreck.w + time * 0.05 * (1.0 if i % 2 == 0 else -1.0), Vector2(depth, depth))
		neon_shape(_wreck_shapes[i], Color(accent, 0.15 + depth * 0.4), 2.5, Color(0.02, 0.02, 0.04))
		# Exposed ribs.
		var first: Vector2 = _wreck_shapes[i][0]
		for k: int in 4:
			var rib_x: float = lerpf(first.x * 0.8, -first.x * 0.3, k / 3.0)
			draw_line(Vector2(rib_x, first.y * 0.8), Vector2(rib_x + 10.0, -first.y * 0.5), Color(accent, 0.1 + depth * 0.2), 2.0)
		pop()
	_draw_cruiser()
	for drone: Vector3 in _drones:
		_draw_drone(Vector2(drone.x, drone.y + sin(time * 0.6 + drone.z) * 10.0), drone.z)


func _draw_cruiser() -> void:
	var drift: float = sin(time * 0.4) * 8.0
	var gap: float = 40.0 + sin(time * 0.3) * 10.0 + reaction * 20.0
	var front := PackedVector2Array([Vector2(0, -80), Vector2(180, -60), Vector2(300, -10), Vector2(300, 20), Vector2(170, 70),
			Vector2(0, 90), Vector2(14, 50), Vector2(-6, 20), Vector2(16, -10), Vector2(-4, -50)])
	var back := PackedVector2Array([Vector2(-300, -70), Vector2(0, -80), Vector2(-14, -40), Vector2(8, -6), Vector2(-12, 30),
			Vector2(4, 60), Vector2(0, 90), Vector2(-300, 80), Vector2(-340, 40), Vector2(-340, -30)])
	var left_offset := Vector2(-gap * 0.5, drift)
	var right_offset := Vector2(gap * 0.5, -drift)
	# Cables between the halves.
	for k: int in 4:
		var y: float = -50.0 + k * 40.0
		var a: Vector2 = Vector2(-6.0, y) + left_offset
		var b: Vector2 = Vector2(6.0, y + 6.0) + right_offset
		var mid: Vector2 = (a + b) * 0.5 + Vector2(0.0, 26.0 + sin(time * 1.5 + k) * 8.0)
		draw_polyline(PackedVector2Array([a, mid.lerp(a, 0.5) + Vector2(0, 10), mid, mid.lerp(b, 0.5) + Vector2(0, 10), b]), Color(secondary, 0.5), 2.0, true)
	for part: Array in [[back, left_offset, -0.04], [front, right_offset, 0.05]]:
		push(Vector2(-20.0, 40.0) + (part[1] as Vector2), part[2] as float)
		var shape: PackedVector2Array = part[0]
		neon_shape(shape, Color(accent, 0.9), 3.0, Color(0.03, 0.025, 0.04))
		if shape == back:
			# Bridge tower and dead engines.
			neon_shape(PackedVector2Array([Vector2(-200, -72), Vector2(-90, -76), Vector2(-110, -120), Vector2(-185, -118)]), Color(accent, 0.8), 2.5, Color(0.03, 0.025, 0.04))
			for y: float in [-35.0, 35.0]:
				neon_shape(PackedVector2Array([Vector2(-340, y - 18), Vector2(-375, y - 26), Vector2(-375, y + 26), Vector2(-340, y + 18)]), Color(accent, 0.6), 2.0, Color(0.03, 0.025, 0.04))
		else:
			for x: float in [80.0, 160.0]:
				draw_line(Vector2(x, -64), Vector2(x, 76), Color(accent, 0.3), 2.0)
		pop()
	# Hot broken edges: glowing ribs on both sides of the cut.
	for k: int in 6:
		var y: float = -60.0 + k * 26.0
		var heat: float = 0.5 + 0.5 * sin(time * 3.0 + k)
		glow_dot(Vector2(-20.0, 40.0) + left_offset + Vector2(-4.0, y), 2.5, Color(gold, heat))
		glow_dot(Vector2(-20.0, 40.0) + right_offset + Vector2(8.0, y), 2.5, Color(gold, 1.0 - heat))
	# Dead windows, one still flickering.
	for i: int in 7:
		var alive: bool = i == 4 and flicker(9.0, 7.0) > 0.0
		draw_rect(Rect2(Vector2(-280.0 + i * 36.0, 10.0) + left_offset, Vector2(14, 8)), Color(gold if alive else accent, 0.8 if alive else 0.15))


func _draw_drone(pos: Vector2, phase: float) -> void:
	var body: PackedVector2Array = arc_points(pos, 24.0, 18.0)
	neon_shape(body, Color(danger, 0.5), 2.0, ink)
	draw_line(pos + Vector2(-24, 0), pos + Vector2(-40, -12), Color(danger, 0.4), 2.0)
	draw_line(pos + Vector2(24, 0), pos + Vector2(40, -12), Color(danger, 0.4), 2.0)
	var wake: float = clampf(sin(time * 0.9 + phase) * 3.0 - 2.0, 0.0, 1.0) + reaction
	var breathe: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(time * 1.5 + phase))
	glow_dot(pos, 4.5, Color(danger, minf(breathe + wake, 1.0)))
	if wake > 0.05:
		var dir: Vector2 = (Vector2(-20.0, 40.0) - pos).normalized().rotated(sin(time + phase) * 0.3)
		light_cone(pos, pos + dir.rotated(-0.15) * 300.0, pos + dir.rotated(0.15) * 300.0, Color(danger, 0.25 * minf(wake, 1.0)))


func _broken_hull(length: float, height: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(-length, -height * 0.6), Vector2(length * 0.4, -height),
			Vector2(length, -height * 0.2), Vector2(length * 0.8, height * 0.5)])
	# Jagged broken end.
	for k: int in 5:
		points.append(Vector2(lerpf(length * 0.6, -length * 0.4, k / 4.0) + rng.randf_range(-12, 12), height * rng.randf_range(0.3, 1.0)))
	points.append(Vector2(-length, height * 0.6))
	return points
