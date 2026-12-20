class_name ReportReadouts
extends Control
## The header's instrument readout: a row of cells with no boxes, split by
## thin dividers. Each cell has a small label, a big value and an LED strip
## under it (the stage cell lights one pip per stage, out of `max_stage`).

const CELL_GAP: float = 28.0
const LABEL_SIZE: int = 15
const VALUE_SIZE: int = 34
const LED_HEIGHT: float = 4.0

## Each entry: [label, value, color, pips lit, pips total (0 = plain strip)].
var entries: Array = []
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	custom_minimum_size = Vector2(_total_width(), 66.0)


func _cell_width(entry: Array) -> float:
	if _font == null:
		return 90.0
	var value_w: float = _font.get_string_size(String(entry[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_SIZE).x
	var label_w: float = _font.get_string_size(String(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
	return maxf(maxf(value_w, label_w + 14.0), 64.0)


func _total_width() -> float:
	var total: float = 0.0
	for entry: Array in entries:
		total += _cell_width(entry) + CELL_GAP * 2.0
	return total


func _draw() -> void:
	if _font == null:
		return
	var palette: NeonPalette = NeonPalette.current()
	var x: float = size.x - _total_width()
	for i: int in entries.size():
		var entry: Array = entries[i]
		var color: Color = entry[2]
		var width: float = _cell_width(entry)
		var left: float = x + CELL_GAP
		if i > 0:
			draw_line(Vector2(x, 6.0), Vector2(x, size.y - 4.0), Color(palette.primary, 0.25), 1.0)
		# Label with a small status light.
		draw_rect(Rect2(left, 6.0, 6.0, 6.0), color)
		draw_string(_font, Vector2(left + 12.0, 14.0), String(entry[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, palette.text_dim)
		draw_string(_font, Vector2(left, 48.0), String(entry[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_SIZE, color)
		_draw_leds(Rect2(left, size.y - LED_HEIGHT - 4.0, width, LED_HEIGHT), color, int(entry[3]), int(entry[4]))
		x += width + CELL_GAP * 2.0


func _draw_leds(rect: Rect2, color: Color, on: int, count: int) -> void:
	if count <= 0:
		draw_rect(rect, Color(color, 0.55))
		return
	var step: float = rect.size.x / float(count)
	for i: int in count:
		draw_rect(Rect2(rect.position.x + float(i) * step, rect.position.y, step - 4.0, rect.size.y), Color(color, 0.9 if i < on else 0.15))
