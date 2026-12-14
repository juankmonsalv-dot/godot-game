class_name AttackTelegraph
extends Node2D
## Neon warnings drawn where an attack is about to land: a line (charge),
## a cone (fan of bullets) or a ring (area or spiral). They fill up and
## pulse faster until the attack fires, so the player can read and dodge it.
## Positions are global. Several warnings can be shown at once.

enum Kind { LINE, CONE, CIRCLE }

const FILL_ALPHA: float = 0.16
const EDGE_WIDTH: float = 3.0
const ARC_POINTS: int = 32

var _warnings: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = -1  # Under the boss and bullets.
	set_process(false)


func warn_line(from: Vector2, to: Vector2, width: float, duration: float, color: Color) -> void:
	_add({kind = Kind.LINE, a = from, b = to, size = width, color = color}, duration)


## Cone from `origin` toward `direction`, `spread_degrees` wide and `length` long.
func warn_cone(origin: Vector2, direction: Vector2, spread_degrees: float, length: float, duration: float, color: Color) -> void:
	_add({kind = Kind.CONE, a = origin, angle = direction.angle(), spread = deg_to_rad(spread_degrees), size = length, color = color}, duration)


func warn_circle(center: Vector2, radius: float, duration: float, color: Color) -> void:
	_add({kind = Kind.CIRCLE, a = center, size = radius, color = color}, duration)


func clear() -> void:
	_warnings.clear()
	set_process(false)
	queue_redraw()


func get_warning_count() -> int:
	return _warnings.size()


func _add(warning: Dictionary, duration: float) -> void:
	if duration <= 0.0:
		return
	warning.total = duration
	warning.left = duration
	Sfx.play(&"boss_warn")
	_warnings.append(warning)
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	for i: int in range(_warnings.size() - 1, -1, -1):
		_warnings[i].left -= delta
		if _warnings[i].left <= 0.0:
			_warnings.remove_at(i)
	if _warnings.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for warning: Dictionary in _warnings:
		var progress: float = 1.0 - warning.left / warning.total
		# Pulses faster as the hit gets closer.
		var pulse: float = 0.5 + 0.5 * sin(progress * progress * 40.0)
		var base: Color = warning.color
		var fill: Color = Color(base, FILL_ALPHA + 0.25 * progress)
		var edge: Color = base.lerp(Color.WHITE, 0.6 * pulse)
		edge.a = 0.5 + 0.5 * progress
		match warning.kind:
			Kind.LINE:
				_draw_line_warning(warning, progress, fill, edge)
			Kind.CONE:
				_draw_cone_warning(warning, progress, fill, edge)
			Kind.CIRCLE:
				_draw_circle_warning(warning, progress, fill, edge)


func _draw_line_warning(warning: Dictionary, progress: float, fill: Color, edge: Color) -> void:
	var from: Vector2 = warning.a
	var to: Vector2 = warning.b
	var side: Vector2 = (to - from).normalized().orthogonal() * warning.size * 0.5
	var lane := PackedVector2Array([from + side, to + side, to - side, from - side])
	draw_colored_polygon(lane, fill)
	draw_line(from + side, to + side, edge, EDGE_WIDTH)
	draw_line(from - side, to - side, edge, EDGE_WIDTH)
	# A bright core that grows from the start to the end of the lane.
	draw_line(from, from.lerp(to, progress), edge, EDGE_WIDTH * 1.5)


func _draw_cone_warning(warning: Dictionary, progress: float, fill: Color, edge: Color) -> void:
	var origin: Vector2 = warning.a
	var half: float = warning.spread * 0.5
	var length: float = warning.size
	var points := PackedVector2Array([origin])
	for i: int in ARC_POINTS + 1:
		var angle: float = warning.angle - half + warning.spread * float(i) / float(ARC_POINTS)
		points.append(origin + Vector2.from_angle(angle) * length)
	draw_colored_polygon(points, fill)
	points.append(origin)
	draw_polyline(points, edge, EDGE_WIDTH)
	draw_arc(origin, length * progress, warning.angle - half, warning.angle + half, ARC_POINTS, edge, EDGE_WIDTH)


func _draw_circle_warning(warning: Dictionary, progress: float, fill: Color, edge: Color) -> void:
	var center: Vector2 = warning.a
	var radius: float = warning.size
	draw_circle(center, radius * progress, fill)
	draw_arc(center, radius, 0.0, TAU, ARC_POINTS * 2, edge, EDGE_WIDTH)
