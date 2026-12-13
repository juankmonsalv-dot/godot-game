class_name FortressTurret
extends BossPart
## One turret of the fortress: a hexagon with a barrel that tracks its aim
## and glows white while charging. Also used for the core (with `is_core`),
## which shows a rotating shield while the turrets live.

const SIDES: int = 6

var is_core: bool = false
var charging: bool = false
## Barrel direction, global angle (the part itself never rotates).
var aim_angle: float = 0.0

var _age: float = 0.0


func _process(delta: float) -> void:
	if not is_active:
		return  # Destroyed or not out yet: nothing to animate.
	_age += delta
	queue_redraw()


func _draw() -> void:
	var body_color: Color = Color.WHITE if is_flashing() and not shielded else color
	draw_circle(Vector2.ZERO, radius * 1.3, Color(color, 0.18 + (0.3 if charging else 0.0)))
	var barrel_length: float = radius * (0.9 if is_core else 1.45)
	var barrel := Vector2.from_angle(aim_angle)
	var barrel_width: float = radius * (0.25 if is_core else 0.4)
	draw_line(barrel * radius * 0.3, barrel * barrel_length, body_color.lightened(0.2), barrel_width)
	draw_colored_polygon(_polygon(radius, _age * (0.6 if is_core else 0.0)), body_color)
	draw_colored_polygon(_polygon(radius * 0.62, 0.0), color.darkened(0.45))
	var heart: Color = Color.WHITE if charging else color.lightened(0.25)
	draw_circle(Vector2.ZERO, radius * (0.3 if not is_core else 0.38), heart)
	if charging:
		draw_arc(Vector2.ZERO, radius * 1.4, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.85), 3.0)
	if shielded:
		var shield: Color = Color(0.55, 0.9, 1.0, 0.95 if is_flashing() else 0.55)
		var points: PackedVector2Array = _polygon(radius * 1.55, -_age * 0.8)
		points.append(points[0])
		draw_polyline(points, shield, 4.0 if is_flashing() else 3.0)


func _polygon(size: float, spin: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in SIDES:
		points.append(Vector2.from_angle(spin + TAU * float(i) / float(SIDES)) * size)
	return points
