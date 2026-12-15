class_name OffscreenIndicator
extends Control
## Arrow on the edge of the screen pointing to a target that is off screen
## (the fugitive, the merchant, a ship in distress). Hidden while the target is
## visible. Put it in a CanvasLayer (the HUD) with a full-screen rect.

## Every indicator joins this group; the minimap draws them as icons.
const GROUP: StringName = &"poi_indicator"

@export var target: Node2D
@export var color: Color = Color(1.0, 0.85, 0.2)
## Distance from the screen edge.
@export var margin: float = 22.0
@export var arrow_size: float = 9.0
## Kind of target ("Portal", "Señal", "Objeto", ...): the minimap picks its icon from it. Not drawn.
@export var label: String = ""

var _arrow_position: Vector2 = Vector2.ZERO
var _arrow_angle: float = 0.0
var _is_showing: bool = false


func _ready() -> void:
	add_to_group(GROUP)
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
	glow.a = 0.12 * pulse
	draw_circle(_arrow_position, arrow_size * 1.3, glow)
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)
