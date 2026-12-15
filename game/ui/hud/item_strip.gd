class_name ItemStrip
extends Control
## The run's items as a row of small neon icons, each in its rarity mount
## (ItemFrame), wrapping to a new row when full. A freshly added item pops in
## with its rarity's flash. Drawn in one _draw, redrawn only when it changes.

const ICON_SIZE: float = 12.0
const SLOT: float = 42.0
const POP_TIME: float = 0.6

var _items: Array[ItemData] = []
var _doubled: Array[bool] = []
var _font: Font
var _pop_index: int = -1
var _pop_time: float = 0.0


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Shows `items`; `doubled` marks the ones the Duplicador doubled. When the
## list grew by one, the new item pops in.
func set_items(items: Array[ItemData], doubled: Array[bool] = []) -> void:
	var grew: bool = items.size() == _items.size() + 1
	_items = items.duplicate()
	_doubled = doubled.duplicate()
	_doubled.resize(_items.size())
	if grew:
		_pop_index = _items.size() - 1
		_pop_time = 0.0
		set_process(true)
	_update_minimum_size()
	queue_redraw()


func _process(delta: float) -> void:
	_pop_time += delta
	if _pop_time >= POP_TIME:
		_pop_index = -1
		set_process(false)
	queue_redraw()


func _columns() -> int:
	return maxi(1, floori(maxf(size.x, custom_minimum_size.x) / SLOT))


func _update_minimum_size() -> void:
	var rows: int = ceili(float(_items.size()) / _columns()) if not _items.is_empty() else 0
	custom_minimum_size.y = rows * SLOT


func _draw() -> void:
	var columns: int = _columns()
	for i: int in _items.size():
		var item: ItemData = _items[i]
		var center := Vector2((i % columns + 0.5) * SLOT, (i / columns + 0.5) * SLOT)
		var scale: float = 1.0
		if i == _pop_index:
			var t: float = clampf(_pop_time / POP_TIME, 0.0, 1.0)
			scale = 1.0 + (1.0 - t) * (0.6 + 0.2 * item.rarity)
			var ring := Color(item.get_rarity_color(), 1.0 - t)
			draw_arc(center, ICON_SIZE * (1.4 + t * (2.0 + item.rarity)), 0.0, TAU, 28, ring, 2.0, true)
		draw_set_transform(center, 0.0, Vector2(scale, scale))
		ItemFrame.draw_slot(self, Vector2.ZERO, ICON_SIZE * 1.3, item.rarity, 0.0, 1.0, 1.0, false)
		if item.is_cursed():
			ItemFrame.draw_curse(self, Vector2.ZERO, ICON_SIZE * 1.3, 0.0)
		ItemIcon.draw_item(self, item, Vector2.ZERO, ICON_SIZE)
		draw_set_transform(Vector2.ZERO)
		if i < _doubled.size() and _doubled[i]:
			draw_string(_font, center + Vector2(4.0, SLOT * 0.5 - 2.0), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12,
					item.get_rarity_color())
