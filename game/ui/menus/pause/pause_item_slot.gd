class_name PauseItemSlot
extends Control
## One owned item in the pause menu's item grid: its icon in its rarity mount.
## Hovering it with the mouse (or focusing it with keys or a pad) emits
## `inspected` so the panel shows what the item does.

signal inspected(item: ItemData)

const SLOT_SIZE: float = 52.0
const ICON_SIZE: float = 14.0

var item: ItemData
var doubled: bool = false
var _hovered: bool = false


func _init(new_item: ItemData = null, is_doubled: bool = false) -> void:
	item = new_item
	doubled = is_doubled
	custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_set_hovered.bind(true))
	focus_exited.connect(_set_hovered.bind(false))


func _set_hovered(value: bool) -> void:
	_hovered = value or has_focus()
	if value:
		inspected.emit(item)
	queue_redraw()


func is_highlighted() -> bool:
	return _hovered


func _draw() -> void:
	if item == null:
		return
	var center: Vector2 = size * 0.5
	var color: Color = item.get_rarity_color()
	if _hovered:
		draw_rect(Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)), Color(color, 0.18))
		draw_rect(Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0)), color, false, 2.0)
	ItemFrame.draw_slot(self, center, ICON_SIZE * 1.3, item.rarity, 10.0, 1.0, 1.0, false)
	if item.is_cursed():
		ItemFrame.draw_curse(self, center, ICON_SIZE * 1.3, 10.0)
	ItemIcon.draw_item(self, item, center, ICON_SIZE)
	if doubled:
		draw_string(NeonUi.PIXEL_FONT, Vector2(size.x - 16.0, 16.0), "x2",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, color)
