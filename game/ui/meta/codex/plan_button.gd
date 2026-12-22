class_name PlanButton
extends Button
## A button that looks like a rolled blueprint: blue grid paper, curled ends
## and a white line drawing. Opens the entry's technical plan.

const PAPER := Color("#12408c")
const LINES := Color("#bfe0ff")

var _hover: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 66.0)
	tooltip_text = "Plano técnico (P)"
	var empty := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, empty)


func _process(delta: float) -> void:
	var target: float = 1.0 if is_hovered() or has_focus() else 0.0
	if _hover != target:
		_hover = move_toward(_hover, target, delta * 7.0)
		queue_redraw()


func _draw() -> void:
	var roll: float = lerpf(20.0, 11.0, _hover)  # unrolls a little under the pointer
	var sheet := Rect2(roll * 0.5, 5.0, size.x - roll, size.y - 10.0)
	draw_rect(sheet, PAPER.lightened(0.08 * _hover))
	var x: float = sheet.position.x + 12.0
	while x < sheet.end.x:
		draw_line(Vector2(x, sheet.position.y), Vector2(x, sheet.end.y), Color(LINES, 0.13), 1.0)
		x += 12.0
	var y: float = sheet.position.y + 8.0
	while y < sheet.end.y:
		draw_line(Vector2(sheet.position.x, y), Vector2(sheet.end.x, y), Color(LINES, 0.13), 1.0)
		y += 12.0
	for left: float in [0.0, size.x - roll]:
		var tube := Rect2(left, 0.0, roll, size.y)
		draw_rect(tube, PAPER.darkened(0.35))
		draw_rect(Rect2(left + roll * 0.25, 2.0, roll * 0.25, size.y - 4.0), PAPER.lightened(0.3))
		draw_rect(tube, Color(LINES, 0.7), false, 1.0)
	# A little ship with its measure lines.
	var c := Vector2(sheet.position.x + 58.0, size.y * 0.5)
	draw_polyline(PackedVector2Array([c + Vector2(24, 0), c + Vector2(-8, -9), c + Vector2(-20, -20), c + Vector2(-14, 0),
			c + Vector2(-20, 20), c + Vector2(-8, 9), c + Vector2(24, 0)]), LINES, 2.0)
	draw_line(c + Vector2(-32, 0), c + Vector2(34, 0), Color(LINES, 0.5), 1.0)
	draw_arc(c, 25.0, 0.0, TAU, 32, Color(LINES, 0.4), 1.0)
	MetaInk.text(self, Vector2(c.x + 48.0, size.y * 0.5 + 9.0), "VER PLANO TÉCNICO", 26, Color.WHITE)
	if _hover > 0.0:
		draw_rect(Rect2(Vector2(-2.0, -2.0), size + Vector2(4.0, 4.0)), Color(NeonPalette.current().accent, _hover), false, 3.0)
