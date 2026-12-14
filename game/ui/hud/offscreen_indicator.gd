class_name OffscreenIndicator
extends Control
## Arrow on the edge of the screen pointing to a target that is off screen
## (the fugitive, the merchant, a ship in distress). Hidden while the target is
## visible. Put it in a CanvasLayer (the HUD) with a full-screen rect.

@export var target: Node2D
@export var color: Color = Color(1.0, 0.85, 0.2)
## Distance from the screen edge.
@export var margin: float = 36.0
@export var arrow_size: float = 18.0
## Short text under the arrow (for example the distance is not shown, a name is).
@export var label: String = ""

var _arrow_position: Vector2 = Vector2.ZERO
var _arrow_angle: float = 0.0
var _is_showing: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var was_showing: bool = _is_showing
	_is_showing = false
	if is_instance_valid(target) and target.is_visible_in_tree():
		var screen: Rect2 = get_viewport_rect()
		var on_screen: Vector2 = target.get_global_transform_with_canvas().origin
		if not screen.grow(-8.0).has_point(on_screen):
			_is_showing = true
			var center: Vector2 = screen.get_center()
			var direction: Vector2 = center.direction_to(on_screen)
			_arrow_angle = direction.angle()
			_arrow_position = _edge_point(screen.grow(-margin), center, direction)
	if _is_showing or was_showing:
		queue_redraw()


## Where a ray from `center` along `direction` leaves `rect`.
static func _edge_point(rect: Rect2, center: Vector2, direction: Vector2) -> Vector2:
	var half: Vector2 = rect.size * 0.5
	var scale_x: float = half.x / absf(direction.x) if absf(direction.x) > 0.0001 else INF
	var scale_y: float = half.y / absf(direction.y) if absf(direction.y) > 0.0001 else INF
	return center + direction * minf(scale_x, scale_y)


func _draw() -> void:
	if not _is_showing:
		return
	var tip: Vector2 = _arrow_position + Vector2.from_angle(_arrow_angle) * arrow_size
	var side: Vector2 = Vector2.from_angle(_arrow_angle + PI * 0.5) * arrow_size * 0.7
	var back: Vector2 = _arrow_position - Vector2.from_angle(_arrow_angle) * arrow_size * 0.4
	var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	var glow: Color = color
	glow.a = 0.25 * pulse
	draw_circle(_arrow_position, arrow_size * 1.5, glow)
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)
	if not label.is_empty():
		var font: Font = get_theme_default_font()
		var size: int = 14
		var text_width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var text_position: Vector2 = _arrow_position - Vector2.from_angle(_arrow_angle) * (arrow_size * 2.2) + Vector2(-text_width * 0.5, 5.0)
		draw_string(font, text_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
