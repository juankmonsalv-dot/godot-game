class_name ConditionList
extends CanvasLayer
## Small list on the right of the screen with the active decision effects:
## curses in red, the rest in cyan. Short by default (name and floors left,
## "Escolta ofendida (1 piso)"); Tab toggles the details
## ("Escolta ofendida (+30 % de daño enemigo · 1 piso)").

const CURSE_COLOR: Color = Color(1.0, 0.35, 0.45)
const EFFECT_COLOR: Color = Color(0.4, 0.95, 1.0)
const TOGGLE_KEY: Key = KEY_TAB

## Shared by every run of the session: the choice survives a restart.
static var show_details: bool = false

var _director: DecisionDirector

@onready var _box: VBoxContainer = %Box


func bind(director: DecisionDirector) -> void:
	_director = director
	director.conditions_changed.connect(_on_conditions_changed.unbind(1))
	_refresh()


func toggle_details() -> void:
	show_details = not show_details
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == TOGGLE_KEY \
			and _director != null and not _director.conditions.is_empty():
		get_viewport().set_input_as_handled()
		toggle_details()


func _on_conditions_changed() -> void:
	_refresh()


func _refresh() -> void:
	for child: Node in _box.get_children():
		child.queue_free()
	if _director == null or _director.conditions.is_empty():
		return
	for i: int in _director.conditions.size():
		var condition: RunCondition = _director.conditions[i]
		var left: int = _director.floors_left[i]
		var text: String = DecisionDirector.describe(condition, left) if show_details \
				else DecisionDirector.describe_duration(left)
		var label := _make_label("%s (%s)" % [condition.display_name, text], 14)
		label.add_theme_color_override(&"font_color", CURSE_COLOR if condition.is_curse else EFFECT_COLOR)
		_box.add_child(label)
	var hint := _make_label("Tab: %s detalles" % ("ocultar" if show_details else "ver"), 12)
	hint.modulate = Color(1.0, 1.0, 1.0, 0.5)
	_box.add_child(hint)


func _make_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
