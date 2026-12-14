extends DecisionIllustration
## Overloaded reactor: a core beating at an impossible rhythm inside turning
## containment rings, electric arcs to the frame, red alarm beacons, hazard
## stripes and a gauge stuck in the red.

const CORE: Vector2 = Vector2(0.0, -40.0)
const ARC_REFRESH: float = 0.07

var _arcs: Array[PackedVector2Array] = []
var _arc_timer: float = 0.0
var _burst: CPUParticles2D


func _build() -> void:
	_burst = add_particles(front_stage, CORE, 50, 1.0, Color(accent.lerp(Color.WHITE, 0.4), 1.0))
	_burst.spread = 180.0
	_burst.initial_velocity_min = 120.0
	_burst.initial_velocity_max = 320.0
	_burst.damping_min = 80.0
	_burst.damping_max = 160.0
	_burst.scale_amount_min = 0.08
	_burst.scale_amount_max = 0.2
	_make_arcs()


func _animate(delta: float) -> void:
	_arc_timer -= delta
	if _arc_timer <= 0.0:
		_arc_timer = ARC_REFRESH
		_make_arcs()


func _on_react(_choice_index: int) -> void:
	_burst.restart()


## A double heartbeat, too fast: 0..1.
func _beat() -> float:
	var t: float = fposmod(time * 1.6, 1.0)
	return maxf(exp(-pow((t - 0.1) * 22.0, 2.0)), 0.7 * exp(-pow((t - 0.3) * 22.0, 2.0)))


func _draw_scene() -> void:
	var beat: float = _beat() + reaction
	_draw_frame()
	_draw_beacons()
	draw_circle(CORE, 300.0, Color(accent, 0.04 + 0.05 * beat))
	_draw_rings(PI, TAU, 0.4)
	for arc: PackedVector2Array in _arcs:
		glow_line(arc, Color(accent.lerp(Color.WHITE, 0.5), 0.9), 1.8)
	# Core.
	var r: float = 62.0 * (1.0 + 0.18 * beat)
	draw_circle(CORE, r * 2.0, Color(accent, 0.1 + 0.1 * beat))
	draw_circle(CORE, r * 1.4, Color(accent, 0.25))
	draw_circle(CORE, r, Color(accent.lerp(Color.WHITE, 0.3), 0.9))
	draw_circle(CORE, r * 0.6, Color(1, 1, 1, 0.95))
	_draw_rings(0.0, PI, 1.0)
	_draw_hazard_band(Vector2(0.0, 330.0))
	_draw_gauge(Vector2(-250.0, 230.0), beat)
	var alarm: bool = fposmod(time, 0.8) < 0.4
	text(Vector2(160.0, 270.0), "¡SOBRECARGA!", 30, Color(danger, 1.0 if alarm else 0.35))


func _make_arcs() -> void:
	_arcs.clear()
	for i: int in 3:
		var angle: float = rng.randf() * TAU
		var to: Vector2 = CORE + Vector2.from_angle(angle) * rng.randf_range(200.0, 330.0) * Vector2(1.0, 0.8)
		var points := PackedVector2Array([CORE + Vector2.from_angle(angle) * 55.0])
		var steps: int = 9
		for k: int in range(1, steps):
			var t: float = float(k) / steps
			var normal: Vector2 = (to - CORE).orthogonal().normalized()
			points.append(points[0].lerp(to, t) + normal * rng.randf_range(-22.0, 22.0))
		points.append(to)
		_arcs.append(points)


func _draw_rings(from: float, to: float, strength: float) -> void:
	var rings: Array[Vector3] = [Vector3(130.0, 50.0, 0.3), Vector3(185.0, 70.0, -0.5), Vector3(240.0, 92.0, 0.9)]
	for i: int in rings.size():
		var ring: Vector3 = rings[i]
		var spin: float = time * (0.8 + i * 0.3) * (1.0 if i % 2 == 0 else -1.0)
		for k: int in 6:
			var a0: float = fposmod(k * TAU / 6.0 + spin, TAU)
			var a1: float = a0 + 0.7
			var s0: float = maxf(a0, from)
			var s1: float = minf(a1, to)
			if s1 > s0:
				glow_line(arc_points(CORE, ring.x, ring.y, s0, s1, ring.z, 8), Color(primary if i == 1 else accent, 0.85 * strength), 3.0)


func _draw_frame() -> void:
	var c := Color(primary, 0.3)
	for side: float in [-1.0, 1.0]:
		var pillar := PackedVector2Array([Vector2(330 * side, -420), Vector2(380 * side, -420), Vector2(380 * side, 300), Vector2(330 * side, 300)])
		neon_shape(pillar, c, 2.0, Color(0.015, 0.02, 0.04))
		for k: int in 6:
			var y: float = -380.0 + k * 110.0
			draw_line(Vector2(330 * side, y), Vector2(380 * side, y + 50.0), c, 2.0)
		# Clamp arm reaching the outer ring.
		glow_line(PackedVector2Array([Vector2(330 * side, -40), Vector2(250 * side, -40)]), Color(primary, 0.5), 4.0)


func _draw_beacons() -> void:
	for side: float in [-1.0, 1.0]:
		var pos := Vector2(355.0 * side, -430.0)
		var angle: float = time * 4.0 * side
		var dir := Vector2(cos(angle), absf(sin(angle)) + 0.3).normalized()
		light_cone(pos, pos + dir.rotated(-0.2) * 600.0, pos + dir.rotated(0.2) * 600.0, Color(danger, 0.18))
		glow_dot(pos, 9.0, Color(danger, 0.6 + 0.4 * absf(sin(angle))))


func _draw_hazard_band(center: Vector2) -> void:
	var width: float = 760.0
	var height: float = 36.0
	draw_rect(Rect2(center - Vector2(width * 0.5, height * 0.5), Vector2(width, height)), Color(0.02, 0.02, 0.02))
	var offset: float = fposmod(time * 40.0, 60.0)
	for k: int in 15:
		var x: float = -width * 0.5 + k * 60.0 - offset
		var stripe := PackedVector2Array([Vector2(x, -height * 0.5), Vector2(x + 30, -height * 0.5), Vector2(x + 12, height * 0.5), Vector2(x - 18, height * 0.5)])
		var clipped := PackedVector2Array()
		for p: Vector2 in stripe:
			clipped.append(center + Vector2(clampf(p.x, -width * 0.5, width * 0.5), p.y))
		draw_colored_polygon(clipped, Color(gold, 0.75))
	glow_line(PackedVector2Array([center + Vector2(-width * 0.5, -height * 0.5), center + Vector2(width * 0.5, -height * 0.5)]), Color(gold, 0.8), 2.0)
	glow_line(PackedVector2Array([center + Vector2(-width * 0.5, height * 0.5), center + Vector2(width * 0.5, height * 0.5)]), Color(gold, 0.8), 2.0)


func _draw_gauge(pos: Vector2, beat: float) -> void:
	glow_arc(pos, 70.0, PI, PI * 1.6, Color(heal, 0.8), 4.0)
	glow_arc(pos, 70.0, PI * 1.6, PI * 1.82, Color(gold, 0.9), 4.0)
	glow_arc(pos, 70.0, PI * 1.82, TAU, Color(danger, 1.0), 4.0)
	var needle: float = PI * 1.93 + sin(time * 23.0) * 0.04 + beat * 0.05
	glow_line(PackedVector2Array([pos, pos + Vector2.from_angle(needle) * 64.0]), Color.WHITE, 2.5)
	glow_dot(pos, 5.0, Color(accent, 1.0))
