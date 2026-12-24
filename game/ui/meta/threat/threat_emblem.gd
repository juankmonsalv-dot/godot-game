class_name ThreatEmblem
extends Control
## The badge of a threat level: a shield with the level's number, in its color,
## with spikes that grow with the level. Locked: a dim outline with a padlock.

@export var level: int = 0:
	set(value):
		level = value
		queue_redraw()
@export var locked: bool = false:
	set(value):
		locked = value
		queue_redraw()
## Lit and framed: the level picked.
@export var picked: bool = false:
	set(value):
		picked = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size * 0.5
	var r: float = s * 0.36
	var color: Color = Color(0.45, 0.48, 0.55, 0.75) if locked else ThreatLevels.color_of(level)
	var width: float = maxf(1.5, s * 0.045)
	if picked:
		draw_circle(c, s * 0.5, Color(color, 0.22))
	if not locked:
		# One spike per level around the top of the shield.
		for i: int in level:
			var angle: float = -PI * 0.5 + (float(i) - float(level - 1) * 0.5) * 0.5
			var way := Vector2.from_angle(angle)
			var side: Vector2 = way.orthogonal() * s * 0.055
			draw_colored_polygon([c + way * r * 0.8 + side, c + way * s * 0.5, c + way * r * 0.8 - side], color)
	var shield := PackedVector2Array([c + Vector2(-r, -r * 0.8), c + Vector2(0.0, -r), c + Vector2(r, -r * 0.8),
			c + Vector2(r * 0.85, r * 0.35), c + Vector2(0.0, r * 1.15), c + Vector2(-r * 0.85, r * 0.35)])
	draw_colored_polygon(shield, Color(color.darkened(0.45 if picked else 0.72), 0.95))
	shield.append(shield[0])
	draw_polyline(shield, Color.WHITE if picked else color, width)
	if locked:
		var w: float = s * 0.24
		draw_arc(c + Vector2(0.0, -w * 0.15), w * 0.32, PI, TAU, 10, Color(1.0, 0.8, 0.3), maxf(1.5, w * 0.16))
		draw_rect(Rect2(c + Vector2(-w * 0.5, -w * 0.15), Vector2(w, w * 0.75)), Color(1.0, 0.8, 0.3))
		return
	var font_size: int = roundi(s * 0.46)
	draw_string(NeonUi.PIXEL_FONT, c + Vector2(-s * 0.5, s * 0.17), str(level), HORIZONTAL_ALIGNMENT_CENTER, s,
			font_size, Color.WHITE if picked else color.lightened(0.35))
