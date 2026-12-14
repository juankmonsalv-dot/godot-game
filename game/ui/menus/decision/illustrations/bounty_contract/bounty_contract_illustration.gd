extends DecisionIllustration
## Bounty contract: a Guild hologram rises from a projector: a turning
## "wanted" poster with the target squad under a crosshair and the reward.

const POSTER_SIZE: Vector2 = Vector2(380.0, 470.0)
const PROJECTOR_Y: float = 340.0
## Target squad silhouettes: position, kind (0 diamond, 1 triangle, 2 hexagon).
const TARGETS: Array[Vector3] = [Vector3(-80, 10, 0), Vector3(0, -30, 2), Vector3(80, 10, 1), Vector3(-40, 60, 1), Vector3(45, 62, 0)]


func _build() -> void:
	var dust: CPUParticles2D = add_particles(back_stage, Vector2(0.0, PROJECTOR_Y - 20.0), 40, 2.4, Color(gold, 0.7))
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(60.0, 6.0)
	dust.direction = Vector2.UP
	dust.spread = 18.0
	dust.initial_velocity_min = 60.0
	dust.initial_velocity_max = 150.0


func _draw_scene() -> void:
	var rise: float = intro(0.2, 1.0)
	var turn: float = sin(time * 0.6) * 0.35
	var squash: float = cos(turn) * rise
	var center := Vector2(0.0, -70.0 + sin(time * 0.9) * 6.0)
	var half: Vector2 = POSTER_SIZE * 0.5 * Vector2(squash, 1.0)
	# Beam from the projector to the poster.
	draw_polygon(PackedVector2Array([Vector2(-50, PROJECTOR_Y - 20), Vector2(50, PROJECTOR_Y - 20), center + Vector2(half.x, half.y), center + Vector2(-half.x, half.y)]),
			PackedColorArray([Color(gold, 0.35), Color(gold, 0.35), Color(gold, 0.04), Color(gold, 0.04)]))
	_draw_projector()
	if rise <= 0.0:
		return
	push(center, 0.0, Vector2(squash, 1.0))
	_draw_poster(rise)
	pop()


func _draw_projector() -> void:
	var base := PackedVector2Array([Vector2(-110, PROJECTOR_Y + 40), Vector2(110, PROJECTOR_Y + 40), Vector2(70, PROJECTOR_Y - 10), Vector2(-70, PROJECTOR_Y - 10)])
	neon_shape(base, Color(gold, 0.8), 3.0)
	glow_line(arc_points(Vector2(0, PROJECTOR_Y - 18), 52.0, 10.0), gold, 2.5)
	for i: int in 5:
		var on: bool = fposmod(time * 3.0 - i, 5.0) < 1.0
		glow_dot(Vector2(-60.0 + i * 30.0, PROJECTOR_Y + 22.0), 3.0, Color(gold if on else primary, 1.0 if on else 0.4))


func _draw_poster(rise: float) -> void:
	var half: Vector2 = POSTER_SIZE * 0.5
	var alpha: float = rise * (0.85 + 0.15 * flicker(1.0, 12.0))
	var glitch: float = 14.0 if flicker(5.0, 3.0) > 0.9 else 0.0
	var c := Color(gold, alpha)
	var frame := PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)])
	neon_shape(frame, c, 3.0, Color(gold, 0.07 * alpha))
	# Corner brackets.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = corner * (half + Vector2(14, 14))
		glow_line(PackedVector2Array([p - Vector2(corner.x * 34.0, 0.0), p, p - Vector2(0.0, corner.y * 34.0)]), c, 2.5)
	# Guild seal and header.
	var seal := Vector2(-half.x + 48.0, -half.y + 50.0)
	glow_line(arc_points(seal, 24.0, 24.0), c, 2.0)
	glow_line(_star(seal, 15.0, 7.0, time * 0.5), c, 1.8, true)
	text(Vector2(glitch + 22.0, -half.y + 66.0), "SE BUSCA", 44, c)
	draw_line(Vector2(-half.x + 20, -half.y + 96), Vector2(half.x - 20, -half.y + 96), Color(gold, 0.4 * alpha), 2.0)
	# Target squad under a turning crosshair.
	var squad_center := Vector2(0.0, -5.0)
	for target: Vector3 in TARGETS:
		var pos: Vector2 = squad_center + Vector2(target.x, target.y) + Vector2(sin(time + target.x), cos(time * 1.3 + target.y)) * 4.0
		neon_shape(_enemy_shape(pos, int(target.z)), Color(danger, alpha), 2.5, Color(danger, 0.15 * alpha))
	var lock: float = 0.5 + 0.5 * sin(time * 2.0)
	var ring: float = lerpf(130.0, 105.0, lock)
	var red := Color(danger, alpha)
	for i: int in 4:
		var a: float = time * 0.8 + i * PI * 0.5
		glow_arc(squad_center, ring, a + 0.2, a + PI * 0.5 - 0.2, red, 2.5)
		var tick: Vector2 = Vector2.from_angle(a + PI * 0.25)
		glow_line(PackedVector2Array([squad_center + tick * (ring - 16.0), squad_center + tick * (ring + 16.0)]), red, 2.5)
	# Reward.
	text(Vector2(-glitch, half.y - 70.0), "RECOMPENSA", 24, Color(gold, 0.75 * alpha))
	text(Vector2(0.0, half.y - 28.0), "×2,5", 42 + int(reaction * 10.0), Color(gold.lerp(Color.WHITE, 0.3 * reaction), alpha))
	# Scanlines rolling down.
	for i: int in 10:
		var y: float = -half.y + fposmod(time * 60.0 + i * POSTER_SIZE.y / 10.0, POSTER_SIZE.y)
		draw_line(Vector2(-half.x, y), Vector2(half.x, y), Color(gold, 0.08 * alpha), 3.0)


func _enemy_shape(pos: Vector2, kind: int) -> PackedVector2Array:
	match kind:
		0:
			return PackedVector2Array([pos + Vector2(0, -20), pos + Vector2(16, 0), pos + Vector2(0, 20), pos + Vector2(-16, 0)])
		1:
			return PackedVector2Array([pos + Vector2(0, -20), pos + Vector2(18, 14), pos + Vector2(-18, 14)])
	return arc_points(pos, 22.0, 22.0, 0.0, TAU, PI / 6.0, 6)


func _star(center: Vector2, outer: float, inner: float, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		var r: float = outer if i % 2 == 0 else inner
		points.append(center + Vector2.from_angle(turn - PI * 0.5 + i * PI / 5.0) * r)
	return points
