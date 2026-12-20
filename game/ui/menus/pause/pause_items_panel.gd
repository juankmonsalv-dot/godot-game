class_name PauseItemsPanel
extends VBoxContainer
## The pause menu's item list: every item of the run as a grid of icons.
## Hovering (or focusing) one shows its name, rarity, description, niche
## stats and curse underneath.

const COLUMNS: int = 9
## Rows shown before the grid scrolls, so a long run still fits the screen.
const MAX_ROWS: int = 3
const HINT_TEXT: String = "Pasa el mouse sobre un objeto para ver qué hace"

var _scroll: ScrollContainer
var _grid: GridContainer
var _name_label: Label
var _rarity_label: Label
var _description_label: Label
var _substat_label: Label
var _curse_label: Label
var _shown: ItemData


func _ready() -> void:
	add_theme_constant_override(&"separation", 6)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override(&"h_separation", 2)
	_grid.add_theme_constant_override(&"v_separation", 2)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_scroll.follow_focus = true
	_scroll.add_child(_grid)
	add_child(_scroll)
	_name_label = _make_label(24, NeonPalette.current().text)
	_rarity_label = _make_label(16, NeonPalette.current().text)
	_description_label = _make_label(18, NeonPalette.current().text)
	_substat_label = _make_label(16, SubstatSheet.COLOR)
	_curse_label = _make_label(16, ItemData.CURSE_COLOR)


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = COLUMNS * PauseItemSlot.SLOT_SIZE
	add_child(label)
	return label


## Fills the grid from the run's inventory (empty list if there is none).
func refresh(inventory: ItemInventory) -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var items: Array[ItemData] = inventory.items if inventory != null else ([] as Array[ItemData])
	for item: ItemData in items:
		var slot := PauseItemSlot.new(item, inventory.is_doubled(item.id))
		slot.inspected.connect(show_item)
		_grid.add_child(slot)
	var rows: int = mini(MAX_ROWS, ceili(float(items.size()) / COLUMNS))
	_scroll.custom_minimum_size = Vector2(COLUMNS * (PauseItemSlot.SLOT_SIZE + 2.0) + 12.0,
			rows * (PauseItemSlot.SLOT_SIZE + 2.0))
	show_item(null)
	if items.is_empty():
		_name_label.text = "Aún no tienes objetos"
		_rarity_label.text = ""


func get_slots() -> Array[PauseItemSlot]:
	var slots: Array[PauseItemSlot] = []
	for child: Node in _grid.get_children():
		if child is PauseItemSlot:
			slots.append(child)
	return slots


func get_shown_item() -> ItemData:
	return _shown


## Shows what `item` does; null shows the hint.
func show_item(item: ItemData) -> void:
	_shown = item
	if item == null:
		_name_label.text = ""
		_name_label.hide()
		_rarity_label.text = HINT_TEXT
		_rarity_label.add_theme_color_override(&"font_color", Color(NeonPalette.current().text, 0.55))
		for label: Label in [_description_label, _substat_label, _curse_label]:
			label.text = ""
			label.hide()
		return
	_name_label.show()
	_name_label.text = item.display_name
	_name_label.add_theme_color_override(&"font_color", item.get_rarity_color())
	_rarity_label.text = item.get_rarity_label()
	_rarity_label.add_theme_color_override(&"font_color", Color(item.get_rarity_color(), 0.8))
	_set_line(_description_label, item.description)
	_set_line(_substat_label, SubstatSheet.describe_item(item))
	_set_line(_curse_label, item.get_curse_text())


func _set_line(label: Label, text: String) -> void:
	label.text = text
	label.visible = text != ""
