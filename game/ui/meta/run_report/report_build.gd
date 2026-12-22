class_name ReportBuild
extends Control
## What the ship was carrying at the end: items in their rarity mounts on the
## left, the deck as punch cards on the right. Hover shows names.

const CARD_SIZE := Vector2(90.0, 92.0)
const CARD_STEP: float = 98.0
const MAX_CARDS: int = 7

var items: Array[ItemData] = []
var _cards: Array[Dictionary] = []  # { "card": CardData, "copies": int }


func set_build(new_items: Array[ItemData], deck: Array[CardData]) -> void:
	items = new_items
	_cards.clear()
	for card: CardData in deck:
		if card == null:
			continue
		var known: bool = false
		for entry: Dictionary in _cards:
			if entry["card"] == card:
				entry["copies"] += 1
				known = true
				break
		if not known:
			_cards.append({"card": card, "copies": 1})
	_cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["copies"] > b["copies"])
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _get_tooltip(at_position: Vector2) -> String:
	for i: int in items.size():
		if at_position.distance_to(_item_spot(i)) <= _item_radius() * 1.2:
			return "%s\n%s" % [items[i].display_name, items[i].description]
	for i: int in _shown_cards():
		if _card_rect(i).has_point(at_position):
			var card: CardData = _cards[i]["card"]
			return "%s\n%s" % [card.display_name, card.description]
	return ""


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	if items.is_empty():
		MetaInk.text(self, Vector2(8.0, size.y * 0.5 + 8.0), "Bodega vacía", 22, palette.text_dim)
	for i: int in items.size():
		ItemFrame.draw_slot(self, _item_spot(i), _item_radius(), items[i].rarity, 0.4, 1.0, 1.0, false)
		if items[i].is_cursed():
			ItemFrame.draw_curse(self, _item_spot(i), _item_radius(), 0.4)
		ItemIcon.draw_item(self, items[i], _item_spot(i), _item_radius() / 1.3)
	for i: int in _shown_cards():
		var card: CardData = _cards[i]["card"]
		var rect: Rect2 = _card_rect(i)
		var color: Color = CardView.type_color(card)
		var corners := PackedVector2Array([rect.position + Vector2(12.0, 0.0), Vector2(rect.end.x, rect.position.y),
				rect.end, Vector2(rect.position.x, rect.end.y), rect.position + Vector2(0.0, 12.0)])
		draw_colored_polygon(corners, color.darkened(0.85))
		corners.append(corners[0])
		draw_polyline(corners, color, 2.0)
		var middle: float = rect.get_center().x
		draw_multiline_string(get_theme_default_font(), rect.position + Vector2(5.0, 19.0), card.display_name,
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0, 15, 2, color)
		MetaInk.text(self, Vector2(middle, rect.position.y + 65.0), "×%d" % _cards[i]["copies"], 24, palette.text, HORIZONTAL_ALIGNMENT_CENTER)
		for hole: int in 10:
			draw_rect(Rect2(rect.position + Vector2(8.0 + hole * 7.0, 74.0 + float((hole * 5 + i) % 2) * 7.0), Vector2(4.0, 5.0)), color)
	var hidden: int = _cards.size() - _shown_cards()
	if hidden > 0:
		MetaInk.text(self, Vector2(size.x - _shown_cards() * CARD_STEP - 6.0, size.y * 0.5 + 8.0), "+%d" % hidden, 22, palette.text_dim, HORIZONTAL_ALIGNMENT_RIGHT)


func _shown_cards() -> int:
	return mini(_cards.size(), MAX_CARDS)


func _card_rect(index: int) -> Rect2:
	var left: float = size.x - float(_shown_cards()) * CARD_STEP + 10.0
	return Rect2(Vector2(left + float(index) * CARD_STEP, (size.y - CARD_SIZE.y) * 0.5), CARD_SIZE)


func _items_width() -> float:
	return size.x - float(_shown_cards()) * CARD_STEP - 50.0


func _item_columns() -> int:
	return maxi(1, floori(_items_width() / _item_step()))


## One row of the biggest mounts that fit; smaller ones in rows when there are many.
func _item_step() -> float:
	var one_row: float = _items_width() / float(maxi(items.size(), 1))
	if one_row >= 56.0:
		return minf(one_row, 80.0)
	return 48.0 if items.size() <= floori(_items_width() / 48.0) * 2 else 32.0


func _item_radius() -> float:
	return _item_step() * 0.39


func _item_spot(index: int) -> Vector2:
	var columns: int = _item_columns()
	var rows: int = ceili(float(items.size()) / float(columns))
	var step: float = _item_step()
	return Vector2(step * (float(index % columns) + 0.5),
			size.y * 0.5 + (float(index / columns) - float(rows - 1) * 0.5) * step)
