class_name ItemChoiceCard
extends Button
## One big card of the item choice (ItemChoiceScreen): the item's hologram in
## its rarity frame, name, rarity, description and curse. Click (or tap, or
## its number key) to take it. Sizes follow the card's height, so it reads the
## same on any screen.

## Highlight grows the card this much.
const HOVER_SCALE: float = 1.03

var item: ItemData
## 0-based position in the row; the key hint shows index + 1.
var index: int = 0

var _time: float = 0.0
var _highlight: float = 0.0
var _rarity_label: Label
var _name_label: Label
var _description_label: Label
var _curse_label: Label
## Amber line with the item's niche stats (SubstatSheet), under the description.
var _substat_label: Label
var _hint_label: Label


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	clip_contents = false
	var empty := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, empty)
	_rarity_label = _make_label()
	_name_label = _make_label()
	_description_label = _make_label()
	_substat_label = _make_label()
	_curse_label = _make_label()
	_hint_label = _make_label()
	_curse_label.add_theme_color_override(&"font_color", ItemData.CURSE_COLOR)
	_substat_label.add_theme_color_override(&"font_color", SubstatSheet.COLOR)
	_description_label.add_theme_color_override(&"font_color", NeonPalette.current().text)
	_hint_label.add_theme_color_override(&"font_color", NeonPalette.current().text_dim)
	mouse_entered.connect(grab_focus)
	resized.connect(_layout)


func set_item(new_item: ItemData, new_index: int) -> void:
	item = new_item
	index = new_index
	var rarity_color: Color = item.get_rarity_color()
	_rarity_label.text = item.get_rarity_label().to_upper()
	_rarity_label.add_theme_color_override(&"font_color", rarity_color)
	_name_label.text = item.display_name
	_name_label.add_theme_color_override(&"font_color", rarity_color)
	_description_label.text = item.description
	_substat_label.text = SubstatSheet.describe_item(item)
	_substat_label.visible = _substat_label.text != ""
	_curse_label.visible = item.is_cursed()
	_curse_label.text = "Maldición: %s" % item.get_curse_text() if item.is_cursed() else ""
	_hint_label.text = "[%d]  Clic para elegir" % (index + 1)
	_layout()


func _process(delta: float) -> void:
	_time += delta
	var target: float = 1.0 if has_focus() and not disabled else 0.0
	_highlight = move_toward(_highlight, target, delta * 8.0)
	pivot_offset = size * 0.5
	if not disabled:
		scale = Vector2.ONE * lerpf(1.0, HOVER_SCALE, _highlight)
	queue_redraw()


func _draw() -> void:
	if item == null:
		return
	var palette: NeonPalette = NeonPalette.current()
	var edge: Color = ItemData.CURSE_COLOR if item.is_cursed() else item.get_rarity_color()
	var style := StyleBoxFlat.new()
	style.bg_color = palette.panel.lerp(Color(edge.darkened(0.85), 0.95), 0.35 + 0.25 * _highlight)
	style.border_color = Color(edge, 0.55 + 0.45 * _highlight)
	style.set_border_width_all(roundi(lerpf(3.0, 5.0, _highlight)))
	style.set_corner_radius_all(roundi(size.y * 0.025))
	style.shadow_color = Color(edge, 0.15 + 0.3 * _highlight)
	style.shadow_size = roundi(10.0 + 14.0 * _highlight)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	# Inner line, like the punched cards of the deck.
	var inset: float = size.y * 0.02
	draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0), Color(edge, 0.18), false, 1.0)
	var center: Vector2 = _icon_center()
	var radius: float = _icon_radius()
	ItemFrame.draw_slot(self, center, radius, item.rarity, _time, 1.0, 1.0 + 0.08 * _highlight, false)
	if item.is_cursed():
		ItemFrame.draw_curse(self, center, radius, _time, 1.0)
	var bob: float = sin(_time * 2.2) * radius * 0.04
	ItemIcon.draw_item(self, item, center + Vector2(0.0, bob), radius / 1.3)
	ItemFrame.draw_pips(self, Vector2(size.x * 0.5, size.y * 0.09), item.rarity, 1.0, size.y * 0.008)


func _icon_center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.32)


func _icon_radius() -> float:
	return minf(size.x * 0.34, size.y * 0.17)


## Places and sizes the labels for the card's current size.
func _layout() -> void:
	if size.y <= 0.0:
		return
	var h: float = size.y
	var pad: float = size.x * 0.08
	var width: float = size.x - pad * 2.0
	_place(_rarity_label, h * 0.035, h * 0.028, width, h * 0.04)
	_place(_name_label, h * 0.54, h * 0.062, width, h * 0.1)
	_place(_description_label, h * 0.65, h * 0.04, width, h * 0.18)
	_place(_substat_label, h * 0.81, h * 0.032, width, h * 0.08)
	_place(_curse_label, h * 0.81, h * 0.032, width, h * 0.12)
	_place(_hint_label, h * 0.935, h * 0.028, width, h * 0.05)
	_flow_curse.call_deferred()


## Every text goes right under the one above, however many lines it takes: a
## long name pushes the description down, and that one the substats and curse.
func _flow_curse() -> void:
	_description_label.position.y = maxf(size.y * 0.65, _name_label.position.y
			+ float(maxi(1, _name_label.get_line_count()) * _name_label.get_line_height()))
	var lines: int = maxi(1, _description_label.get_line_count())
	var y: float = _description_label.position.y + size.y * 0.015 \
			+ float(lines * _description_label.get_line_height())
	if _substat_label.visible:
		_substat_label.position.y = y
		y += size.y * 0.01 + float(maxi(1, _substat_label.get_line_count()) * _substat_label.get_line_height())
	if _curse_label.visible:
		_curse_label.position.y = y


func _place(label: Label, top: float, font_size: float, width: float, height: float) -> void:
	label.position = Vector2((size.x - width) * 0.5, top)
	label.size = Vector2(width, height)
	label.add_theme_font_size_override(&"font_size", maxi(10, roundi(font_size)))


func _make_label() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	add_child(label)
	return label
