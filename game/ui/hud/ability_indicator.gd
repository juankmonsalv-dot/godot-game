class_name AbilityIndicator
extends Control
## HUD badge of the ship's own ability: name, key and a cooldown sweep.
## Top left, under the HUD text. bind() it to the ShipAbilityController.

const SIZE: Vector2 = Vector2(210.0, 64.0)
const ICON_RADIUS: float = 26.0
const KEY_TEXT: String = "ESPACIO"
## On touch screens the button of TouchControls uses it, not a key.
const TOUCH_TEXT: String = "LISTA"

var _controller: ShipAbilityController
var _flash: float = 0.0
var _was_cooling: bool = false
var _charges: int = -1
var _ability: ShipAbility


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 12.0
	offset_right = 12.0 + SIZE.x
	offset_top = 96.0
	offset_bottom = 96.0 + SIZE.y
	custom_minimum_size = SIZE


func bind(controller: ShipAbilityController) -> void:
	_controller = controller
	controller.ability_ready.connect(_on_ready)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(_controller):
		visible = false
		return
	# Only while something moves (flash, cooldown) or changed: an idle icon keeps its drawing.
	var charges: int = _controller.get_charges()
	var is_cooling: bool = _controller.get_cooldown_ratio() > 0.0
	if _flash > 0.0 or is_cooling or _was_cooling or charges != _charges or _controller.ability != _ability:
		queue_redraw()
	_was_cooling = is_cooling
	_charges = charges
	_ability = _controller.ability
	_flash = maxf(0.0, _flash - delta * 3.0)


## Dark wedge = time left (`ratio` of the cooldown). Also the touch button's.
static func draw_cooldown(canvas: CanvasItem, center: Vector2, radius: float, ratio: float) -> void:
	var points := PackedVector2Array([center])
	var steps: int = 24
	for i: int in steps + 1:
		var angle: float = -PI * 0.5 + TAU * ratio * float(i) / steps
		points.append(center + Vector2.from_angle(angle) * radius)
	canvas.draw_colored_polygon(points, Color(0.0, 0.0, 0.0, 0.55))


func _on_ready(_ability: ShipAbility) -> void:
	_flash = 1.0


func _draw() -> void:
	if not is_instance_valid(_controller) or _controller.ability == null:
		return
	var ability: ShipAbility = _controller.ability
	var color: Color = ability.color
	var center := Vector2(ICON_RADIUS + 4.0, SIZE.y * 0.5)
	var ratio: float = _controller.get_cooldown_ratio()
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.02, 0.03, 0.08, 0.75))
	draw_circle(center, ICON_RADIUS, Color(color, 0.18 if ratio > 0.0 else 0.45))
	if ratio > 0.0:
		draw_cooldown(self, center, ICON_RADIUS, ratio)
	var ring: Color = color.lerp(Color.WHITE, _flash) if ratio <= 0.0 else Color(color, 0.5)
	draw_arc(center, ICON_RADIUS, 0.0, TAU, 40, ring, 3.0)
	var font: Font = ThemeDB.fallback_font
	var text_x: float = center.x + ICON_RADIUS + 10.0
	draw_string(font, Vector2(text_x, 26.0), ability.display_name, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, 18, Color(1, 1, 1, 0.95))
	if _controller.max_charges > 1:
		draw_string(font, center + Vector2(-ICON_RADIUS, 8.0), "×%d" % _controller.get_charges(),
				HORIZONTAL_ALIGNMENT_CENTER, ICON_RADIUS * 2.0, 22, Color.WHITE if ratio <= 0.0 else Color.TRANSPARENT)
	var ready_text: String = TOUCH_TEXT if DisplayServer.is_touchscreen_available() else KEY_TEXT
	var sub: String = ready_text if ratio <= 0.0 else "%.1f s" % _controller.get_cooldown_left()
	draw_string(font, Vector2(text_x, 48.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14,
			Color(color, 0.9))
	if ratio > 0.0:
		var seconds: String = str(ceili(_controller.get_cooldown_left()))
		draw_string(font, center + Vector2(-ICON_RADIUS, 7.0), seconds, HORIZONTAL_ALIGNMENT_CENTER,
				ICON_RADIUS * 2.0, 20, Color.WHITE)
