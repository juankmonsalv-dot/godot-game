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
	# Neon vector style (see ShipArt): dark fill, glowing outlines, bright heart.
	var line_color: Color = Color.WHITE if is_flashing() and not shielded else color
	var width: float = clampf(radius * 0.11, 1.5, 4.0)
	draw_circle(Vector2.ZERO, radius * 1.3, Color(color, 0.08 + (0.22 if charging else 0.0)))
	var barrel_length: float = radius * (0.9 if is_core else 1.45)
	var barrel_width: float = radius * (0.25 if is_core else 0.4)
	var barrel := Vector2.from_angle(aim_angle)
	var side: Vector2 = barrel.orthogonal() * barrel_width * 0.5
	var start: Vector2 = barrel * radius * 0.3
	var tip: Vector2 = barrel * barrel_length
	var tube := PackedVector2Array([start + side, tip + side, tip - side, start - side])
	_draw_neon(tube, line_color, width * 0.8)
	_draw_neon(_polygon(radius, _age * (0.6 if is_core else 0.0)), line_color, width)
	var panel: PackedVector2Array = _polygon(radius * 0.62, 0.0)
	panel.append(panel[0])
	draw_polyline(panel, ShipArt.glow(color, self, 0.55), width * 0.5)
	var heart: Color = Color.WHITE if charging else color
	var heart_size: float = radius * (0.3 if not is_core else 0.38)
	draw_circle(Vector2.ZERO, heart_size, ShipArt.glow(heart, self, 0.6))
	draw_circle(Vector2.ZERO, heart_size * 0.5, ShipArt.glow(Color.WHITE, self))
	if charging:
		draw_arc(Vector2.ZERO, radius * 1.4, 0.0, TAU, 32, ShipArt.glow(Color(1.0, 1.0, 1.0, 0.85), self), 3.0)
	if shielded:
		var shield: Color = Color(0.55, 0.9, 1.0, 0.95 if is_flashing() else 0.55)
		var points: PackedVector2Array = _polygon(radius * 1.55, -_age * 0.8)
		points.append(points[0])
		draw_polyline(points, ShipArt.glow(shield, self, 0.75), 4.0 if is_flashing() else 3.0)


## Dark fill, soft halo and bright outline: the shared neon look.
func _draw_neon(points: PackedVector2Array, line_color: Color, width: float) -> void:
	draw_colored_polygon(points, Color(color.darkened(ShipArt.FILL_DARKEN), ShipArt.FILL_ALPHA))
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	if not ShipArt.is_hdr(self):
		draw_polyline(loop, Color(line_color, ShipArt.HALO_ALPHA), width * 3.0)
	draw_polyline(loop, ShipArt.glow(line_color, self), width)


func _polygon(size: float, spin: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in SIDES:
		points.append(Vector2.from_angle(spin + TAU * float(i) / float(SIDES)) * size)
	return points
