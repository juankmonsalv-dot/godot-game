class_name MapButton
extends Button
## A button that looks like a folded star map: creased paper, a dotted route
## with stops and a cross at the end. Opens the run's flight map.

const FOLDS: int = 4
const ROUTE: Array[Vector2] = [Vector2(0.1, 0.66), Vector2(0.27, 0.36), Vector2(0.45, 0.62), Vector2(0.63, 0.3), Vector2(0.84, 0.46)]
const PAPER := Color("#d9b877")
const INK := Color("#4a2c1c")
const MARK := Color("#c8283c")

var _hover: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(250.0, 70.0)
	tooltip_text = "Mapa del vuelo (M)"
	var empty := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, empty)


func _process(delta: float) -> void:
	var target: float = 1.0 if is_hovered() or has_focus() else 0.0
	if _hover != target:
		_hover = move_toward(_hover, target, delta * 7.0)
		queue_redraw()


func _draw() -> void:
	var step: float = size.x / float(FOLDS)
	var fold: float = lerpf(13.0, 5.0, _hover)  # opens flat under the pointer
	var top: float = 6.0
	var bottom: float = size.y - 8.0
	for i: int in FOLDS:
		var left: float = fold if i % 2 == 0 else 0.0
		var right: float = 0.0 if i % 2 == 0 else fold
		var a := Vector2(step * i, top + left)
		var b := Vector2(step * (i + 1), top + right)
		var c := Vector2(step * (i + 1), bottom - fold + right)
		var d := Vector2(step * i, bottom - fold + left)
		var shade: float = (0.0 if i % 2 == 0 else 0.17) - _hover * 0.05
		draw_colored_polygon(PackedVector2Array([a + Vector2(4, 6), b + Vector2(4, 6), c + Vector2(4, 6), d + Vector2(4, 6)]), Color(0.0, 0.0, 0.0, 0.45))
		draw_colored_polygon(PackedVector2Array([a, b, c, d]), PAPER.darkened(maxf(shade, 0.0)).lightened(maxf(-shade, 0.0)))
		for line: int in [1, 2, 3]:
			draw_line(a.lerp(d, line * 0.25), b.lerp(c, line * 0.25), Color(INK, 0.13), 1.0)
		draw_line(b, c, Color(INK, 0.35), 2.0)
		draw_polyline(PackedVector2Array([a, b]), Color(INK, 0.8), 2.0)
		draw_polyline(PackedVector2Array([d, c]), Color(INK, 0.8), 2.0)
	var points: Array[Vector2] = []
	for spot: Vector2 in ROUTE:
		points.append(Vector2(spot.x * size.x, lerpf(top, bottom, spot.y * 0.55 - 0.02)))
	for i: int in points.size() - 1:
		draw_dashed_line(points[i], points[i + 1], INK, 3.0, 7.0)
	for i: int in points.size() - 1:
		draw_circle(points[i], 6.0, INK)
		draw_circle(points[i], 3.0, PAPER)
	var end: Vector2 = points[-1]
	draw_line(end - Vector2(9, 9), end + Vector2(9, 9), MARK, 5.0)
	draw_line(end - Vector2(9, -9), end + Vector2(9, -9), MARK, 5.0)
	MetaInk.text(self, Vector2(size.x * 0.5, bottom - 9.0), "VER MAPA DEL VUELO", 18, INK, HORIZONTAL_ALIGNMENT_CENTER)
	if _hover > 0.0:
		draw_rect(Rect2(Vector2(-3.0, 1.0), size + Vector2(6.0, 0.0)), Color(NeonPalette.current().accent, _hover), false, 3.0)
