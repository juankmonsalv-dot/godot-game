extends Control
## Pixel frame drawn behind another control of the main menu (keys, missions): dark glass, a
## bright header line and cut corners with rivets.

const STEP: float = 4.0

var target: Control
var color: Color = Color(0.36, 0.9, 1.0)
var margin: Vector2 = Vector2(18.0, 14.0)


func _init(p_target: Control = null, p_color: Color = Color(0.36, 0.9, 1.0)) -> void:
	target = p_target
	color = p_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	target.resized.connect(_fit)
	get_viewport().size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit.call_deferred()


## A panel refilled with wrapping text settles some frames later, without a last `resized`.
func _process(_delta: float) -> void:
	if size != _wanted_size():
		_fit()


func _wanted_size() -> Vector2:
	return target.size.max(target.get_combined_minimum_size()) + margin * 2.0


func _fit() -> void:
	position = target.position - margin
	size = _wanted_size()
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var c: float = STEP * 3.0
	var shape := PackedVector2Array([Vector2(c, 0), Vector2(w - c, 0), Vector2(w - c, STEP), Vector2(w - STEP, c - STEP),
			Vector2(w, c), Vector2(w, h - c), Vector2(w - c, h), Vector2(c, h), Vector2(0, h - c), Vector2(0, c)])
	draw_colored_polygon(shape, Color(0.02, 0.03, 0.08, 0.86))
	for y: int in range(int(STEP * 2.0), int(h - STEP), 6):
		draw_rect(Rect2(STEP, y, w - STEP * 2.0, 1.0), Color(color, 0.035))
	# Edges, brighter on top; corners in steps.
	draw_rect(Rect2(c, 0, w - c * 2.0, STEP), Color(color, 0.9))
	draw_rect(Rect2(c, h - 2.0, w - c * 2.0, 2.0), Color(color, 0.35))
	draw_rect(Rect2(0, c, 2.0, h - c * 2.0), Color(color, 0.35))
	draw_rect(Rect2(w - 2.0, c, 2.0, h - c * 2.0), Color(color, 0.35))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := Vector2(corner.x * w, corner.y * h)
		var inward := Vector2(1.0 - 2.0 * corner.x, 1.0 - 2.0 * corner.y)
		for k: int in 3:
			var p: Vector2 = at + inward * Vector2(STEP * (0.5 + k), STEP * (2.5 - k))
			draw_rect(Rect2(p - Vector2.ONE * STEP * 0.5, Vector2.ONE * STEP), Color(color, 0.9))
	# Header tab.
	draw_rect(Rect2(c + STEP, STEP, 46.0, STEP), Color(color, 0.45))
	draw_rect(Rect2(w - c - STEP - 10.0, STEP * 2.0, 10.0, 3.0), Color(color, 0.6))
