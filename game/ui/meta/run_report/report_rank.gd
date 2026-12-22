class_name ReportRank
extends Control
## The run's grade as a stamped hexagon. `stamp` (0..1) drops it on the paper:
## it comes in big and see-through and lands with a flash.

const COLORS: Dictionary = {
	"S": Color(1.0, 0.45, 0.95), "A": Color(1.0, 0.82, 0.25), "B": Color(0.3, 0.9, 1.0),
	"C": Color(0.35, 1.0, 0.55), "D": Color(0.6, 0.68, 0.8),
}

var letter: String = "D"
var stamp: float = 0.0:
	set(value):
		stamp = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if stamp <= 0.0:
		return
	var color: Color = COLORS.get(letter, Color.WHITE)
	var grow: float = lerpf(2.2, 1.0, stamp)
	var radius: float = minf(size.x, size.y) * 0.5 * grow
	var center: Vector2 = size * 0.5
	var outer: PackedVector2Array = _hexagon(center, radius)
	draw_colored_polygon(outer.slice(0, 6), Color(color.darkened(0.8), 0.9 * stamp))
	draw_polyline(outer, Color(color, stamp), 4.0)
	draw_polyline(_hexagon(center, radius * 0.88), Color(color, 0.4 * stamp), 2.0)
	var font_size: int = roundi(radius * 1.6)
	MetaInk.text(self, center + Vector2(0.0, radius * 0.5), letter, font_size, Color(color, stamp), HORIZONTAL_ALIGNMENT_CENTER)


func _hexagon(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 7:
		points.append(center + Vector2.from_angle(PI / 6.0 + float(i) * PI / 3.0) * radius)
	return points
