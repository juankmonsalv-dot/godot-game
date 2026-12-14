extends DecisionIllustration
## Pirate toll: three red fighters close the way, each with a flickering
## holographic skull above it. The leader sweeps a searchlight over you and
## projects the price of the toll.

const FIGHTER: PackedVector2Array = [
	Vector2(90, 0), Vector2(25, -20), Vector2(-5, -72), Vector2(-42, -72), Vector2(-26, -20),
	Vector2(-62, -12), Vector2(-62, 12), Vector2(-26, 20), Vector2(-42, 72), Vector2(-5, 72), Vector2(25, 20)]
const COCKPIT: PackedVector2Array = [Vector2(48, 0), Vector2(20, -9), Vector2(8, 0), Vector2(20, 9)]

## Formation: position, scale, phase.
const FORMATION: Array[Vector3] = [Vector3(70, 10, 1.55), Vector3(-200, -230, 1.05), Vector3(-200, 250, 1.05)]


func _build() -> void:
	for slot: Vector3 in FORMATION:
		var exhaust: CPUParticles2D = add_particles(back_stage, Vector2(slot.x - 66.0 * slot.z, slot.y), 18, 0.6, Color(danger, 0.8))
		exhaust.direction = Vector2.LEFT
		exhaust.spread = 12.0
		exhaust.initial_velocity_min = 90.0
		exhaust.initial_velocity_max = 160.0


func _draw_scene() -> void:
	var arrive: float = intro(0.0, 1.2)
	var leader: Vector2 = _slot_pos(0, arrive)
	# Searchlight from the leader's nose, sweeping towards the player.
	var sweep: float = sin(time * 0.8) * 0.35
	var nose: Vector2 = leader + Vector2(110.0, 0.0)
	var reach: float = 700.0
	light_cone(nose, nose + Vector2.from_angle(sweep - 0.13) * reach, nose + Vector2.from_angle(sweep + 0.13) * reach, Color(danger, 0.22 + reaction * 0.3))
	for i: int in FORMATION.size():
		var pos: Vector2 = _slot_pos(i, arrive)
		var size: float = FORMATION[i].z
		_draw_fighter(pos, size, i)
		_draw_skull(pos + Vector2(-10.0, -120.0 * size), 30.0 * size, float(i))
	# The toll, projected by the leader.
	var blink: float = 0.75 + 0.25 * sign(sin(time * 5.0))
	text(leader + Vector2(10.0, 170.0), "PEAJE: 40 ¢", 34, Color(danger.lerp(gold, 0.3), blink * arrive))


func _slot_pos(index: int, arrive: float) -> Vector2:
	var slot: Vector3 = FORMATION[index]
	var start := Vector2(slot.x - 700.0, slot.y - 200.0)
	var pos: Vector2 = start.lerp(Vector2(slot.x, slot.y), intro(index * 0.15, 1.1))
	return pos + Vector2(sin(time * 0.7 + index) * 6.0, sin(time * 1.1 + index * 2.0) * 10.0) * arrive


func _draw_fighter(pos: Vector2, size: float, index: int) -> void:
	push(pos, sin(time * 0.9 + index) * 0.04, Vector2(size, size))
	neon_shape(FIGHTER, danger, 3.0, ink)
	neon_shape(COCKPIT, Color(gold, 0.9), 2.0, Color(gold, 0.25))
	draw_line(Vector2(-20, -48), Vector2(10, -48), Color(danger, 0.5), 2.0)
	draw_line(Vector2(-20, 48), Vector2(10, 48), Color(danger, 0.5), 2.0)
	# Wing guns.
	for y: float in [-60.0, 60.0]:
		glow_line(PackedVector2Array([Vector2(-4, y), Vector2(40, y)]), danger, 2.5)
		glow_dot(Vector2(42, y), 2.5 + reaction * 3.0, Color(gold, 0.6 + reaction * 0.4))
	glow_dot(Vector2(-64, 0), 6.0 + 1.5 * flicker(float(index), 25.0), Color(danger.lerp(Color.WHITE, 0.3), 0.9))
	pop()


## A skull hologram: flickers, has scanlines and a projector beam. Drawn
## unscaled (antialiasing feathers by one unit, so tiny scaled shapes blur).
func _draw_skull(pos: Vector2, size: float, seed_value: float) -> void:
	var alpha: float = 0.6 + 0.3 * flicker(seed_value, 8.0)
	if flicker(seed_value + 3.0, 4.0) > 0.88:
		alpha *= 0.3
	var c := Color(danger.lerp(Color(1.0, 0.7, 0.7), 0.25), alpha)
	draw_polygon(PackedVector2Array([pos + Vector2(0.0, size * 3.4), pos + Vector2(-size * 1.1, size * 0.8), pos + Vector2(size * 1.1, size * 0.8)]),
			PackedColorArray([Color(danger, 0.3 * alpha), Color(danger, 0.0), Color(danger, 0.0)]))
	var head: PackedVector2Array = arc_points(pos + Vector2(0.0, -0.1 * size), size, size * 0.95, PI * 0.82, PI * 2.18, 0.0, 24)
	head.append(pos + Vector2(0.55, 0.9) * size)
	head.append(pos + Vector2(-0.55, 0.9) * size)
	draw_colored_polygon(head, Color(danger, 0.18 * alpha))
	glow_line(head, c, 2.0, true)
	for x: float in [-0.4, 0.4]:
		var eye: Vector2 = pos + Vector2(x, -0.05) * size
		draw_circle(eye, 0.26 * size, Color(ink, 0.9))
		glow_line(arc_points(eye, 0.26 * size, 0.26 * size, 0.0, TAU, 0.0, 14), c, 1.5)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0, 0.25) * size, pos + Vector2(0.12, 0.5) * size, pos + Vector2(-0.12, 0.5) * size]), Color(ink, 0.9))
	for x: float in [-0.3, -0.1, 0.1, 0.3]:
		draw_line(pos + Vector2(x, 0.62) * size, pos + Vector2(x, 0.9) * size, c, 1.5)
	# Scanlines.
	var scan: float = fposmod(time * 1.5 + seed_value * 0.3, 1.0)
	for i: int in 6:
		var y: float = -1.0 + fposmod(scan + i / 6.0, 1.0) * 1.9
		draw_line(pos + Vector2(-1.0, y) * size, pos + Vector2(1.0, y) * size, Color(danger, 0.15 * alpha), 1.0)
