class_name ReportCard
extends Control
## A punched log card of the report (the same punch card face as the hand):
## a title and a few "name ...... value" lines printed on it.

const PADDING := Vector2(28.0, 12.0)
const STRIP_SPACE: float = 40.0
const LINE_HEIGHT: float = 30.0

var _face: PunchCardFace
var _box: VBoxContainer


func _init(title: String, color: Color, lines: Array, seed_text: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, PADDING.y + 34.0 + LINE_HEIGHT * float(lines.size()) + STRIP_SPACE)
	_face = PunchCardFace.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.empty = false
	_face.edge_color = color
	_face.max_uses = 1
	_face.set_pattern_seed(seed_text)
	add_child(_face)
	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.offset_left = PADDING.x
	_box.offset_right = -PADDING.x * 0.6
	_box.offset_top = PADDING.y
	_box.add_theme_constant_override(&"separation", 0)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var head := Label.new()
	head.text = title.to_upper()
	head.add_theme_font_size_override(&"font_size", 22)
	head.add_theme_color_override(&"font_color", color)
	_box.add_child(head)
	for line: Array in lines:
		_add_line(String(line[0]), String(line[1]), line[2] if line.size() > 2 else Color(1, 1, 1, 0.9))


func _add_line(key: String, value: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = LINE_HEIGHT
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(row)
	var name_label := Label.new()
	name_label.text = key
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override(&"font_size", 19)
	name_label.add_theme_color_override(&"font_color", NeonPalette.current().text_dim)
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_font_size_override(&"font_size", 22)
	value_label.add_theme_color_override(&"font_color", color)
	row.add_child(value_label)
