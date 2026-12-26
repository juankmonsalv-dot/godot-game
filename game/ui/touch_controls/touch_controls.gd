class_name TouchControls
extends CanvasLayer
## On-screen controls for phones and tablets (mainly the web build).
## Left half: floating stick that moves the ship. Right half: floating stick
## that aims and fires while held. Tapping a card of the hand plays it (a thumb
## that lands on a card and slides becomes a stick instead). A round button on
## the right edge pauses, and a bigger one in the corner uses the ship's ability
## (it shows the cooldown, and hides when the ship has none).
## Only shows on touch screens (or with force_visible);
## keyboard and mouse keep working as before.
## While the run is live, mouse-from-touch is off so the thumbs don't aim the
## ship; when the tree pauses (menus, rewards, shop) or the run turns the
## controls off (`enabled`, end-of-run report) it comes back so taps press
## buttons.

const STICK_RADIUS: float = 120.0
const KNOB_RADIUS: float = 46.0
const DEAD_ZONE: float = 0.18
const BUTTON_RADIUS: float = 50.0
const BUTTON_MARGIN: float = 74.0
const ABILITY_RADIUS: float = 66.0
## Centre of the ability button, from the bottom right corner.
const ABILITY_OFFSET: Vector2 = Vector2(92.0, 92.0)
const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const MOVE_UP: StringName = &"move_up"
const MOVE_DOWN: StringName = &"move_down"
const SHOOT: StringName = &"shoot"
## A finger on a card that moves further than this is steering, not tapping.
const TAP_SLOP: float = 30.0
## [action, label, place] of each round button; places count from the bottom up.
const BUTTONS: Array = [[&"ui_cancel", "II", 3]]
const COLOR_RING: Color = Color(0.45, 0.85, 1.0, 0.35)
const COLOR_KNOB: Color = Color(0.45, 0.85, 1.0, 0.55)
const COLOR_AIM: Color = Color(1.0, 0.45, 0.75, 0.55)
const COLOR_BUTTON: Color = Color(0.05, 0.1, 0.2, 0.55)
const COLOR_BUTTON_EDGE: Color = Color(0.45, 0.85, 1.0, 0.7)

## Show even without a touch screen (tests, trying it on a PC).
@export var force_visible: bool = false

## Off = the run is over: controls hide and taps go to the screen on top, even
## though the tree is not paused.
var enabled: bool = true

var _enabled: bool = false
var _live: bool = false
var _move_touch: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _move_vector: Vector2 = Vector2.ZERO
var _aim_touch: int = -1
var _aim_origin: Vector2 = Vector2.ZERO
var _aim_vector: Vector2 = Vector2.ZERO
## Touch index -> button index, so a held button lights up.
var _held_buttons: Dictionary = {}
## Touch index -> [CardHandView, slot, where it landed]: fingers resting on a card.
var _held_cards: Dictionary = {}
## Finger on the ability button (-1 = none).
var _ability_touch: int = -1
var _ability: ShipAbilityController
var _canvas: Control


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_enabled = force_visible or DisplayServer.is_touchscreen_available()
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	_canvas.visible = false
	set_process(_enabled)
	set_process_input(_enabled)


func _exit_tree() -> void:
	if _enabled:
		_release_all()
		Input.emulate_mouse_from_touch = true


func _process(_delta: float) -> void:
	var live: bool = enabled and not get_tree().paused
	if live != _live:
		_live = live
		_canvas.visible = live
		Input.emulate_mouse_from_touch = not live
		if not live:
			_release_all()
	if live:
		if not is_instance_valid(_ability):
			_ability = get_tree().get_first_node_in_group(ShipAbilityController.GROUP) as ShipAbilityController
		_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if not _live:
		return
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
		get_viewport().set_input_as_handled()


## Current move stick value (-1..1 per axis), for tests.
func get_move_vector() -> Vector2:
	return _move_vector


## Centre of button `index` (see BUTTONS) in viewport coordinates.
func get_button_center(index: int) -> Vector2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var step: float = BUTTON_RADIUS * 2.0 + 22.0
	return Vector2(size.x - BUTTON_MARGIN, size.y - BUTTON_MARGIN - step * int(BUTTONS[index][2]))


## Centre of the ship ability button in viewport coordinates.
func get_ability_center() -> Vector2:
	return get_viewport().get_visible_rect().size - ABILITY_OFFSET


## False when the ship has no ability of its own (or it was destroyed).
func has_ability_button() -> bool:
	return is_instance_valid(_ability) and _ability.ability != null


func _on_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		var button: int = _button_at(touch.position)
		if button >= 0:
			_held_buttons[touch.index] = button
			_send_action(BUTTONS[button][0])
		elif _is_on_ability(touch.position):
			_ability_touch = touch.index
			_send_action(ShipAbilityController.ACTION)
		elif not _hold_card(touch):
			_start_stick(touch.index, touch.position)
		return
	_held_buttons.erase(touch.index)
	if touch.index == _ability_touch:
		_ability_touch = -1
	if _held_cards.has(touch.index):
		var slot: int = _held_cards[touch.index][1]
		_drop_card(touch.index)
		if not touch.canceled:
			_send_action(CardHand.SLOT_ACTIONS[slot])
		return
	if touch.index == _move_touch:
		_move_touch = -1
		_set_move(Vector2.ZERO)
	elif touch.index == _aim_touch:
		_aim_touch = -1
		_aim_vector = Vector2.ZERO
		Input.action_release(SHOOT)


## Free stick of the half where the finger landed, if any.
func _start_stick(index: int, origin: Vector2) -> void:
	var half: float = get_viewport().get_visible_rect().size.x * 0.5
	if origin.x < half and _move_touch < 0:
		_move_touch = index
		_move_origin = origin
		_set_move(Vector2.ZERO)
	elif origin.x >= half and _aim_touch < 0:
		_aim_touch = index
		_aim_origin = origin
		_aim_vector = Vector2.ZERO


## The card is played on release, so a thumb can still land there to steer.
func _hold_card(touch: InputEventScreenTouch) -> bool:
	for node: Node in get_tree().get_nodes_in_group(CardHandView.GROUP):
		var hand := node as CardHandView
		var slot: int = hand.get_slot_at(touch.position)
		if slot >= 0:
			_held_cards[touch.index] = [hand, slot, touch.position]
			hand.set_slot_held(slot, true)
			return true
	return false


func _drop_card(index: int) -> void:
	var held: Array = _held_cards[index]
	_held_cards.erase(index)
	if is_instance_valid(held[0]):
		(held[0] as CardHandView).set_slot_held(held[1], false)


func _on_drag(drag: InputEventScreenDrag) -> void:
	if _held_cards.has(drag.index):
		var origin: Vector2 = _held_cards[drag.index][2]
		if origin.distance_to(drag.position) <= TAP_SLOP:
			return
		_drop_card(drag.index)
		_start_stick(drag.index, origin)
	if drag.index == _move_touch:
		_set_move(_stick_value(_move_origin, drag.position))
	elif drag.index == _aim_touch:
		_aim_vector = _stick_value(_aim_origin, drag.position)
		if _aim_vector.length() > DEAD_ZONE:
			_set_aim(_aim_vector)
			Input.action_press(SHOOT)
		else:
			Input.action_release(SHOOT)


func _stick_value(origin: Vector2, position: Vector2) -> Vector2:
	return ((position - origin) / STICK_RADIUS).limit_length(1.0)


func _set_move(value: Vector2) -> void:
	_move_vector = value if value.length() > DEAD_ZONE else Vector2.ZERO
	_press_axis(MOVE_RIGHT, MOVE_LEFT, _move_vector.x)
	_press_axis(MOVE_DOWN, MOVE_UP, _move_vector.y)


func _press_axis(positive: StringName, negative: StringName, value: float) -> void:
	if value > 0.0:
		Input.action_press(positive, value)
		Input.action_release(negative)
	elif value < 0.0:
		Input.action_press(negative, -value)
		Input.action_release(positive)
	else:
		Input.action_release(positive)
		Input.action_release(negative)


func _set_aim(direction: Vector2) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if &"aim_direction" in node:
			node.set(&"aim_direction", direction.normalized())


## A tap acts like the key: pressed then released. It goes straight to the
## viewport because Input.parse_input_event() with an action releases every
## other held action (Godot 4.3): the ship would stop and cease fire.
func _send_action(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input.call_deferred(event)


func _button_at(position: Vector2) -> int:
	for i: int in BUTTONS.size():
		if position.distance_to(get_button_center(i)) <= BUTTON_RADIUS * 1.15:
			return i
	return -1


func _is_on_ability(position: Vector2) -> bool:
	return has_ability_button() and position.distance_to(get_ability_center()) <= ABILITY_RADIUS * 1.1


func _release_all() -> void:
	_ability_touch = -1
	_move_touch = -1
	_aim_touch = -1
	_aim_vector = Vector2.ZERO
	_held_buttons.clear()
	for index: int in _held_cards.keys():
		_drop_card(index)
	_set_move(Vector2.ZERO)
	Input.action_release(SHOOT)


func _draw_controls() -> void:
	var font: Font = ThemeDB.fallback_font
	for i: int in BUTTONS.size():
		var center: Vector2 = get_button_center(i)
		var held: bool = _held_buttons.values().has(i)
		_canvas.draw_circle(center, BUTTON_RADIUS, COLOR_BUTTON_EDGE if held else COLOR_BUTTON)
		_canvas.draw_arc(center, BUTTON_RADIUS, 0.0, TAU, 40, COLOR_BUTTON_EDGE, 3.0)
		var label: String = BUTTONS[i][1]
		var font_size: int = 34
		var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		_canvas.draw_string(font, center + Vector2(-text_size.x * 0.5, font_size * 0.35), label,
				HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color.WHITE)
	if has_ability_button():
		_draw_ability(font)
	if _move_touch >= 0:
		_draw_stick(_move_origin, _move_vector, COLOR_KNOB)
	if _aim_touch >= 0:
		_draw_stick(_aim_origin, _aim_vector, COLOR_AIM)


## Ability button: lit in the ability's colour when ready; dark wedge and
## seconds while it recharges.
func _draw_ability(font: Font) -> void:
	var center: Vector2 = get_ability_center()
	var color: Color = _ability.ability.color
	var ratio: float = _ability.get_cooldown_ratio()
	var ready: bool = ratio <= 0.0
	_canvas.draw_circle(center, ABILITY_RADIUS, COLOR_BUTTON)
	_canvas.draw_circle(center, ABILITY_RADIUS,
			Color(color, 0.7 if _ability_touch >= 0 else (0.35 if ready else 0.12)))
	if not ready:
		AbilityIndicator.draw_cooldown(_canvas, center, ABILITY_RADIUS, ratio)
	_canvas.draw_arc(center, ABILITY_RADIUS, 0.0, TAU, 48, Color(color, 0.95 if ready else 0.4), 4.0)
	# Two words go on two lines, so long names stay readable on a phone.
	var label: String = _ability.ability.display_name if ready else str(ceili(_ability.get_cooldown_left()))
	var width: float = ABILITY_RADIUS * 2.0 - 10.0
	var font_size: int = 22 if ready else 40
	var height: float = font.get_multiline_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, width, font_size).y
	_canvas.draw_multiline_string(font, center + Vector2(-width * 0.5, font.get_ascent(font_size) - height * 0.5),
			label, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, Color.WHITE)
	if _ability.max_charges > 1:
		_canvas.draw_string(font, center + Vector2(-width * 0.5, ABILITY_RADIUS * 0.7),
				"×%d" % _ability.get_charges(), HORIZONTAL_ALIGNMENT_CENTER, width, 20, Color.WHITE)


func _draw_stick(origin: Vector2, value: Vector2, knob: Color) -> void:
	_canvas.draw_arc(origin, STICK_RADIUS, 0.0, TAU, 48, COLOR_RING, 4.0)
	_canvas.draw_circle(origin + value * STICK_RADIUS, KNOB_RADIUS, knob)
