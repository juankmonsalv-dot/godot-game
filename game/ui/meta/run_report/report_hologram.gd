class_name ReportHologram
extends Control
## Holographic projection of the run's ship: an emitter on the floor, a light
## cone, turning rings and the ship in see-through cyan with moving scanlines
## and a little flicker. Animates while the tree is paused.

const SHIP_RADIUS: float = 70.0

var ship: ShipData
var holo_color: Color = Color(0.3, 0.95, 1.0)
var _time: float = 0.0
var _body: ShipBody
var _flicker: float = 1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body = ShipBody.new()
	_body.design = ship.design if ship != null else &"player"
	_body.color = holo_color
	_body.radius = SHIP_RADIUS
	_body.rotation = -PI * 0.5
	_body.show_behind_parent = true  # scanlines and the sweep go over it
	add_child(_body)
	resized.connect(_place)
	_place()


func _place() -> void:
	if _body != null:
		_body.position = _ship_center()


func _ship_center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.42)


func _process(delta: float) -> void:
	_time += delta
	# Mostly steady, with a short dip now and then.
	_flicker = 0.55 if _rng.randf() < 0.025 else lerpf(_flicker, 1.0, 0.25)
	if _body != null:
		_body.position = _ship_center() + Vector2(0.0, sin(_time * 1.6) * 4.0)
		_body.modulate = Color(0.55, 1.0, 1.0, 0.8 * _flicker)  # cyan tint
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = _ship_center()
	var base := Vector2(size.x * 0.5, size.y - 26.0)
	var c: Color = holo_color
	# Light cone from the emitter up past the ship.
	var top_y: float = center.y - SHIP_RADIUS * 1.25
	var half_top: float = SHIP_RADIUS * 1.45
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-34.0, 0.0), base + Vector2(34.0, 0.0),
		Vector2(base.x + half_top, top_y), Vector2(base.x - half_top, top_y),
	]), Color(c, 0.07 * _flicker))
	# Turning rings around the ship (flattened ellipses).
	for i: int in 3:
		var r: float = SHIP_RADIUS * (1.05 + 0.22 * float(i))
		var start: float = _time * (0.8 - 0.35 * float(i)) + float(i)
		_draw_ellipse_arc(center + Vector2(0.0, SHIP_RADIUS * 0.35), Vector2(r, r * 0.28), start, start + PI * 1.3, Color(c, (0.45 - 0.12 * float(i)) * _flicker), 1.5)
	# Scanlines over the ship area and one bright sweep.
	var area := Rect2(center.x - half_top, top_y, half_top * 2.0, base.y - top_y - 12.0)
	var y: float = area.position.y + fposmod(_time * 18.0, 6.0)
	while y < area.end.y:
		draw_line(Vector2(area.position.x + 20.0, y), Vector2(area.end.x - 20.0, y), Color(c, 0.05), 1.0)
		y += 6.0
	var sweep: float = area.position.y + fposmod(_time * 70.0, area.size.y)
	draw_line(Vector2(area.position.x + 10.0, sweep), Vector2(area.end.x - 10.0, sweep), Color(c, 0.35 * _flicker), 2.0)
	# Emitter on the floor.
	_draw_ellipse_arc(base, Vector2(46.0, 10.0), 0.0, TAU, Color(c, 0.9), 2.0)
	_draw_ellipse_arc(base, Vector2(30.0, 6.0), 0.0, TAU, Color(c, 0.5), 1.5)
	draw_rect(Rect2(base.x - 56.0, base.y + 10.0, 112.0, 4.0), Color(c, 0.35))


func _draw_ellipse_arc(at: Vector2, radii: Vector2, from: float, to: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	var steps: int = 40
	for i: int in steps + 1:
		var a: float = lerpf(from, to, float(i) / float(steps))
		points.append(at + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_polyline(points, color, width)
