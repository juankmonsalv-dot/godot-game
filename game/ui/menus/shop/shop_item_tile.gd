class_name ShopItemTile
extends Button
## One item for sale: its own neon icon in the rarity mount on the left (never
## drawn as a card), and name, rarity and effect on the right. The mount
## turns slowly while the mouse or the focus is on the tile.

const ICON_SIZE: float = 30.0
const ICON_AREA: float = 104.0

var item: ItemData
var _sold: bool = false
var _hovered: bool = false
var _time: float = 0.0
var _name: Label
var _rarity: Label
var _description: Label


func _ready() -> void:
	clip_contents = true
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_set_hovered.bind(true))
	focus_exited.connect(_set_hovered.bind(false))
	var text_box := VBoxContainer.new()
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	text_box.offset_left = ICON_AREA
	text_box.offset_right = -12.0
	text_box.offset_top = 10.0
	text_box.offset_bottom = -8.0
	text_box.add_theme_constant_override(&"separation", 2)
	add_child(text_box)
	_name = _label(19)
	text_box.add_child(_name)
	_rarity = _label(14)
	text_box.add_child(_rarity)
	_description = _label(14)
	_description.add_theme_constant_override(&"line_spacing", 0)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_description.add_theme_color_override(&"font_color", NeonPalette.current().text_dim.lightened(0.25))
	text_box.add_child(_description)
	set_process(false)
	_refresh()


func set_item(new_item: ItemData) -> void:
	item = new_item
	if is_node_ready():
		_refresh()


func set_sold(sold: bool) -> void:
	if sold == _sold:
		return
	_sold = sold
	disabled = sold
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if item == null:
		return
	var center := Vector2(ICON_AREA * 0.5 + 4.0, size.y * 0.5)
	var alpha: float = 0.35 if _sold else 1.0
	ItemFrame.draw_slot(self, center, ICON_SIZE * 1.35, item.rarity, _time, alpha, 1.0, true)
	ItemHologram.draw_item(self, item, center, ICON_SIZE * 1.25, _time, alpha)
	if _sold:
		var palette: NeonPalette = NeonPalette.current()
		draw_line(Vector2(10.0, size.y - 10.0), Vector2(size.x - 10.0, 10.0), Color(palette.text_dim, 0.6), 2.0, true)


func _refresh() -> void:
	if item == null or _name == null:
		return
	var color: Color = item.get_rarity_color()
	_name.text = item.display_name
	_name.add_theme_color_override(&"font_color", item.color.lightened(0.3))
	_rarity.text = item.get_rarity_label().to_upper()
	_rarity.add_theme_color_override(&"font_color", color)
	_description.text = item.description
	tooltip_text = item.description
	var style: StyleBoxFlat = NeonUi.card_style(color.darkened(0.35))
	var bright: StyleBoxFlat = NeonUi.card_style(color.lightened(0.2))
	add_theme_stylebox_override(&"normal", style)
	add_theme_stylebox_override(&"disabled", style)
	add_theme_stylebox_override(&"hover", bright)
	add_theme_stylebox_override(&"focus", bright)
	add_theme_stylebox_override(&"pressed", bright)
	queue_redraw()


func _set_hovered(hovered: bool) -> void:
	_hovered = hovered and not _sold
	set_process(_hovered or item != null and item.rarity >= ItemData.Rarity.KEY)
	queue_redraw()


func _label(font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.clip_text = false
	return label
