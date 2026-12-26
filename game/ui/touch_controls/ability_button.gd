class_name AbilityButton
extends Control
## Touch button of the ship's own ability, drawn as a control of its cockpit:
## one picture per ability (tools/ability_buttons/), lit when ready, sunk while
## held, dark while it recharges with the light rising from the bottom.
## TouchControls places it and reads the taps.

## Also the touch area.
const RADIUS: float = 80.0
const ART_PATH: String = "res://assets/textures/ability_buttons/%s.png"
## Side of one frame of the picture: ready, pressed, off.
const FRAME: float = 80.0
## A quick tap still shows the button going down.
const PRESS_TIME: float = 0.12
const FLASH_TIME: float = 0.35
const RISING_LIGHT: Color = Color(0.62, 0.62, 0.62)

var _controller: ShipAbilityController
var _ability: ShipAbility
var _art: Texture2D
var _press_left: float = 0.0
var _flash_left: float = 0.0
var _was_ready: bool = true


static func get_art_path(ability: ShipAbility) -> String:
	return ART_PATH % ability.id


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2.ONE * RADIUS * 2.0


## False when the ship has no ability of its own (or it was destroyed).
func has_ability() -> bool:
	return is_instance_valid(_controller) and _controller.ability != null


## Every frame of the live run: where it goes and if a finger is on it.
func place(center: Vector2, held: bool) -> void:
	if not is_instance_valid(_controller):
		_controller = get_tree().get_first_node_in_group(ShipAbilityController.GROUP) as ShipAbilityController
	visible = has_ability()
	if not visible:
		return
	position = (center - size * 0.5).round()
	if _ability != _controller.ability:
		_ability = _controller.ability
		var path: String = get_art_path(_ability)
		_art = load(path) as Texture2D if ResourceLoader.exists(path) else null
	var delta: float = get_process_delta_time()
	_press_left = PRESS_TIME if held else maxf(0.0, _press_left - delta)
	_flash_left = maxf(0.0, _flash_left - delta)
	var now_ready: bool = _controller.is_ready()
	if now_ready and not _was_ready:
		_flash_left = FLASH_TIME
	_was_ready = now_ready
	queue_redraw()


func _draw() -> void:
	if not has_ability():
		return
	var ratio: float = _controller.get_cooldown_ratio()
	var is_lit: bool = ratio <= 0.0
	if _art == null:
		_draw_plain(is_lit)
	elif _press_left > 0.0:
		_draw_frame(1)
	elif is_lit:
		_draw_frame(0)
	else:
		_draw_frame(2)
		_draw_frame(0, 1.0 - ratio, RISING_LIGHT)
	if _flash_left > 0.0:
		var fade: float = _flash_left / FLASH_TIME
		draw_arc(size * 0.5, lerpf(RADIUS * 1.15, RADIUS * 0.8, fade), 0.0, TAU, 48,
				Color(_ability.color.lerp(Color.WHITE, 0.5), fade), 5.0)
	if not is_lit:
		_draw_text(str(ceili(_controller.get_cooldown_left())), RADIUS + 18.0, 52)
	elif _controller.max_charges > 1:
		_draw_text("×%d" % _controller.get_charges(), RADIUS * 2.0 - 8.0, 28)


## `part` = how much of the picture shows, from the bottom up.
func _draw_frame(index: int, part: float = 1.0, tint: Color = Color.WHITE) -> void:
	var rows: float = roundf(FRAME * part)
	var texel: float = size.x / FRAME
	draw_texture_rect_region(_art, Rect2(0.0, (FRAME - rows) * texel, size.x, rows * texel),
			Rect2(FRAME * index, FRAME - rows, FRAME, rows), tint)


## Abilities without a picture yet.
func _draw_plain(is_lit: bool) -> void:
	var color: Color = _ability.color
	draw_circle(size * 0.5, RADIUS * 0.8, Color(0.05, 0.1, 0.2, 0.55))
	draw_circle(size * 0.5, RADIUS * 0.8, Color(color, 0.7 if _press_left > 0.0 else (0.35 if is_lit else 0.12)))
	draw_arc(size * 0.5, RADIUS * 0.8, 0.0, TAU, 48, Color(color, 0.95 if is_lit else 0.4), 4.0)


func _draw_text(text: String, baseline: float, font_size: int) -> void:
	var font: Font = NeonUi.PIXEL_FONT
	draw_string_outline(font, Vector2(0.0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 12, Color(0.02, 0.03, 0.08))
	draw_string(font, Vector2(0.0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color.WHITE)
