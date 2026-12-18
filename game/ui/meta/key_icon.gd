class_name KeyIcon
extends Control
## A boss key drawn as a jump beacon (diamond core, antenna, signal rings).
## Locked: a dim outline with a padlock. Used by the key-found screen, the main
## menu and the stage picker.

@export var color: Color = Color(0.4, 0.9, 1.0):
	set(value):
		color = value
		queue_redraw()
@export var locked: bool = false:
	set(value):
		locked = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(40.0, 40.0)


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size * 0.5 + Vector2(0.0, s * 0.06)
	var r: float = s * 0.3
	var tint: Color = Color(0.45, 0.48, 0.55, 0.7) if locked else color
	if not locked:
		for i: int in 2:
			draw_arc(c, r * (1.35 + 0.35 * i), -PI * 0.85, -PI * 0.15, 16,
					Color(tint, 0.45 - 0.18 * i), maxf(1.5, s * 0.035))
	draw_line(c - Vector2(0.0, r), c - Vector2(0.0, r * 1.55), tint, maxf(1.5, s * 0.04))
	draw_circle(c - Vector2(0.0, r * 1.6), s * 0.045, tint)
	var diamond := PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r * 0.8, 0.0),
			c + Vector2(0.0, r), c + Vector2(-r * 0.8, 0.0)])
	if locked:
		diamond.append(diamond[0])
		draw_polyline(diamond, tint, maxf(1.5, s * 0.04))
		_draw_padlock(c, s * 0.22)
	else:
		draw_colored_polygon(diamond, Color(tint.darkened(0.55), 0.95))
		diamond.append(diamond[0])
		draw_polyline(diamond, tint, maxf(1.5, s * 0.045))
		draw_circle(c, r * 0.32, tint.lightened(0.5))


func _draw_padlock(c: Vector2, w: float) -> void:
	var body := Rect2(c + Vector2(-w * 0.5, -w * 0.15), Vector2(w, w * 0.75))
	draw_arc(c + Vector2(0.0, -w * 0.15), w * 0.32, PI, TAU, 10, Color(1, 0.8, 0.3), maxf(1.5, w * 0.14))
	draw_rect(body, Color(1, 0.8, 0.3))
