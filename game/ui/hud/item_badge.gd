class_name ItemBadge
extends Control
## One item's icon in its rarity mount, for toasts and menus. show_item()
## plays the rarity's entrance (bigger flash and rings for rarer items).

@export var icon_size: float = 26.0

var item: ItemData
var _time: float = 10.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_item(new_item: ItemData) -> void:
	item = new_item
	_time = 0.0
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time > 1.5 and (item == null or (item.rarity < ItemData.Rarity.KEY and not item.is_cursed())):
		set_process(false)


func _draw() -> void:
	if item == null:
		return
	var center: Vector2 = size * 0.5
	var rarity_color: Color = item.get_rarity_color()
	var t: float = clampf(_time / 0.5, 0.0, 1.0)
	for ring: int in item.rarity + 1:
		var rt: float = clampf(_time / 0.7 - ring * 0.15, 0.0, 1.0)
		if rt > 0.0 and rt < 1.0:
			draw_arc(center, icon_size * (1.2 + rt * (1.5 + item.rarity)), 0.0, TAU, 32,
					ItemIcon.glow(Color(rarity_color, 1.0 - rt), self, 0.6), 2.0, true)
	var scale: float = 1.0 + (1.0 - t) * (1.0 - t) * 0.8
	draw_set_transform(center, 0.0, Vector2(scale, scale))
	ItemFrame.draw_slot(self, Vector2.ZERO, icon_size * 1.3, item.rarity, _time, 1.0, 1.0, false)
	if item.is_cursed():
		ItemFrame.draw_curse(self, Vector2.ZERO, icon_size * 1.3, _time)
	ItemIcon.draw_item(self, item, Vector2.ZERO, icon_size)
	draw_set_transform(Vector2.ZERO)
