class_name DecisionScreen
extends CanvasLayer
## Full-screen decision event: an animated illustration of the event on the
## left (DecisionEventData.illustration, or a generic one) and, on the right, a
## panel with title, text and one button per choice (keys 1-4 too). After the choice it shows what happened and a
## Continue button. Runs while the game is paused. Knows nothing of the rules:
## the DecisionDirector opens it and applies the choice.

signal choice_made(index: int)
signal closed()

const CHOICE_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
const PANEL_WIDTH: float = 700.0
## Space kept for the panel on the right; the illustration gets the rest.
const PANEL_SPACE: float = 800.0
const GENERIC_ILLUSTRATION: PackedScene = preload("res://ui/menus/decision/illustrations/generic/generic_illustration.tscn")

var is_open: bool = false
var _choosing: bool = false
var _buttons: Array[Button] = []
var _event: DecisionEventData
var _illustration: DecisionIllustration

@onready var _art: Node2D = %Art
@onready var _center: CenterContainer = %Center
@onready var _panel: PanelContainer = %Panel
@onready var _title: Label = %TitleLabel
@onready var _text: Label = %TextLabel
@onready var _choices: VBoxContainer = %Choices
@onready var _result: Label = %ResultLabel
@onready var _continue: Button = %ContinueButton


func _ready() -> void:
	hide()
	_continue.pressed.connect(_on_continue_pressed)
	_center.offset_left = -PANEL_SPACE
	_text.custom_minimum_size.x = PANEL_WIDTH - 56.0
	_result.custom_minimum_size.x = PANEL_WIDTH - 56.0
	get_viewport().size_changed.connect(_on_viewport_resized)


## Shows the event. `money` and `max_hull` decide which choices are disabled.
func open(event: DecisionEventData, money: int, max_hull: int) -> void:
	_event = event
	_show_illustration()
	_title.text = event.title
	_title.add_theme_color_override(&"font_color", event.color)
	_text.text = event.text
	_set_frame_color(event.color)
	for child: Node in _choices.get_children():
		child.queue_free()
	_buttons.clear()
	var first: Button = null
	for i: int in event.choices.size():
		var choice: DecisionChoice = event.choices[i]
		var blocked: String = choice.get_block_reason(money, max_hull)
		var button: Button = _make_choice_button(i, choice, blocked)
		button.pressed.connect(_on_choice_pressed.bind(i))
		_choices.add_child(button)
		_buttons.append(button)
		if first == null and not button.disabled:
			first = button
	_choices.show()
	_result.hide()
	_continue.hide()
	_choosing = true
	is_open = true
	show()
	if first != null:
		first.grab_focus()


## Replaces the choices with what happened.
func show_result(text: String) -> void:
	_choosing = false
	_choices.hide()
	_result.text = text
	_result.show()
	_continue.show()
	_continue.grab_focus()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_choosing = false
	hide()
	_clear_illustration()
	closed.emit()


## Presses choice `index` as the player would (tests and keys 1-4).
func choose(index: int) -> void:
	if not _choosing or index < 0 or index >= _buttons.size() or _buttons[index].disabled:
		return
	_choosing = false
	if _illustration != null:
		_illustration.react(index)
	choice_made.emit(index)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	var key: Key = (event as InputEventKey).keycode
	if _choosing and CHOICE_KEYS.has(key):
		get_viewport().set_input_as_handled()
		choose(CHOICE_KEYS.find(key))


func _on_choice_pressed(index: int) -> void:
	choose(index)


func _on_continue_pressed() -> void:
	close()


## The event's own illustration, or the generic one.
func _show_illustration() -> void:
	_clear_illustration()
	var scene: PackedScene = _event.illustration if _event != null and _event.illustration != null else GENERIC_ILLUSTRATION
	var node: Node = scene.instantiate()
	_illustration = node as DecisionIllustration
	if _illustration == null:
		push_warning("Decision illustration must extend DecisionIllustration: %s" % scene.resource_path)
		node.free()
		_illustration = GENERIC_ILLUSTRATION.instantiate() as DecisionIllustration
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var art_area := Rect2(0.0, 0.0, maxf(viewport_size.x - PANEL_SPACE + 40.0, viewport_size.x * 0.4), viewport_size.y)
	_illustration.setup(_event, art_area, viewport_size)
	_art.add_child(_illustration)


func _clear_illustration() -> void:
	if _illustration != null:
		_illustration.queue_free()
		_illustration = null


func _on_viewport_resized() -> void:
	if is_open:
		_show_illustration()


## Button with the choice name and, below it, the hint in a smaller font.
## Labels inside the button: a Button's own wrapped text does not grow it.
func _make_choice_button(index: int, choice: DecisionChoice, blocked: String) -> Button:
	var button := Button.new()
	button.disabled = blocked != ""
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 18)
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 2)
	margin.add_child(box)
	var dim: float = 0.45 if button.disabled else 1.0
	box.add_child(_make_label("%d.  %s" % [index + 1, choice.label], 20, Color(1.0, 1.0, 1.0, dim)))
	if choice.hint != "":
		box.add_child(_make_label(choice.hint, 15, Color(0.7, 0.9, 1.0, 0.85 * dim)))
	if blocked != "":
		box.add_child(_make_label(blocked, 14, Color(1.0, 0.4, 0.45, 0.9)))
	button.add_child(margin)
	button.custom_minimum_size = Vector2(PANEL_WIDTH - 56.0, 0.0)
	# Wrapped labels know their height only inside the tree: follow it.
	var fit: Callable = func() -> void:
		button.custom_minimum_size.y = margin.get_combined_minimum_size().y
	margin.minimum_size_changed.connect(fit)
	fit.call_deferred()
	return button


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(PANEL_WIDTH - 92.0, 0.0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	return label


func _set_frame_color(color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.08, 0.9)
	style.border_color = color
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.shadow_color = Color(color, 0.35)
	style.shadow_size = 18
	style.set_content_margin_all(28.0)
	_panel.add_theme_stylebox_override(&"panel", style)
