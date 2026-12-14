class_name DebugListTab
extends VBoxContainer
## One tab of the debug panel: a search box, a list of resources and buttons
## that act on the selected one. Double click (or Enter) runs the first button.
## The panel fills it: set_entries(), add_button(), optional add_extra().

## A button ran: `text` is its status for the panel.
signal action_done(text: String)
## The search box got or lost the keyboard (the panel pauses the game while
## typing, so WASD and Q/E/R do not reach the ship).
signal typing_changed(typing: bool)

const LIST_HEIGHT: float = 330.0
const FONT_SIZE: int = 15

## func(resource: Resource) -> String: the line shown for each entry.
var label_for: Callable

var _entries: Array[Resource] = []
var _visible_entries: Array[Resource] = []
var _actions: Array[Callable] = []
var _search := LineEdit.new()
var _list := ItemList.new()
var _buttons := HFlowContainer.new()


func _init() -> void:
	add_theme_constant_override(&"separation", 6)
	_search.placeholder_text = "Buscar…"
	_search.clear_button_enabled = true
	_search.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_search.text_changed.connect(func(_text: String) -> void: refresh())
	_search.focus_entered.connect(typing_changed.emit.bind(true))
	_search.focus_exited.connect(typing_changed.emit.bind(false))
	_search.text_submitted.connect(_on_search_submitted)
	add_child(_search)
	_list.custom_minimum_size = Vector2(0.0, LIST_HEIGHT)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.focus_mode = Control.FOCUS_NONE
	_list.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_list.item_activated.connect(func(_index: int) -> void: _run(0))
	add_child(_list)
	_buttons.add_theme_constant_override(&"h_separation", 6)
	_buttons.add_theme_constant_override(&"v_separation", 6)
	add_child(_buttons)


func set_entries(entries: Array[Resource]) -> void:
	_entries = entries
	refresh()


## Adds a button under the list. `action` is func(resource: Resource) -> String.
func add_button(text: String, action: Callable) -> Button:
	var button := _make_button(text)
	var index: int = _actions.size()
	_actions.append(action)
	button.pressed.connect(_run.bind(index))
	_buttons.add_child(button)
	return button


## Any other control (a count selector, a toggle) after the buttons.
func add_extra(control: Control) -> void:
	add_child(control)


## Rebuilds the list with the search filter (keeps the selection if it is still shown).
func refresh() -> void:
	var selected: Resource = get_selected()
	var filter: String = _search.text.strip_edges().to_lower()
	_list.clear()
	_visible_entries.clear()
	for entry: Resource in _entries:
		var line: String = label_for.call(entry) if label_for.is_valid() else DebugCatalog.get_label(entry)
		if not filter.is_empty() and not line.to_lower().contains(filter):
			continue
		_visible_entries.append(entry)
		_list.add_item(line)
		var color: Variant = entry.get(&"color")
		if color is Color:
			_list.set_item_custom_fg_color(_list.item_count - 1, (color as Color).lightened(0.35))
		if entry == selected:
			_list.select(_list.item_count - 1)


func get_selected() -> Resource:
	var picked: PackedInt32Array = _list.get_selected_items()
	if picked.is_empty() or picked[0] >= _visible_entries.size():
		return null
	return _visible_entries[picked[0]]


## For tests: selects the first entry whose line contains `text`.
func select_matching(text: String) -> bool:
	for i: int in _visible_entries.size():
		if _list.get_item_text(i).contains(text):
			_list.select(i)
			return true
	return false


func get_entry_count() -> int:
	return _visible_entries.size()


func _run(index: int) -> void:
	var entry: Resource = get_selected()
	if entry == null:
		action_done.emit("Elige algo de la lista")
		return
	var text: String = _actions[index].call(entry)
	refresh()
	action_done.emit(text)


## Enter in the search box: pick the first match (and leave the box).
func _on_search_submitted(_text: String) -> void:
	if _list.item_count > 0 and _list.get_selected_items().is_empty():
		_list.select(0)
	_search.release_focus()


static func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"DebugButton"
	return button
