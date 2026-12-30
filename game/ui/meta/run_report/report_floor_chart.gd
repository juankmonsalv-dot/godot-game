class_name ReportFloorChart
extends Control
## Bar chart of the run floor by floor: enemies destroyed (main bars) and hull
## lost (thin red bars beside them). The last floor of a lost run is marked.
## Bars take the colour of the floor's theme, bosses show their sprite and the
## items taken hang under each floor. `progress` (0..1) grows the bars; tweened by the report.

const LEFT: float = 40.0
const BOTTOM: float = 66.0
const TOP: float = 40.0
const GRID_LINES: int = 4

var numbers: PackedInt32Array = []
var kills: PackedInt32Array = []
var hits: PackedInt32Array = []
## Theme id (or "boss:<id>") and items taken, one per floor. Optional.
var themes: Array[StringName] = []
var items: Array[Array] = []
var lost: bool = false
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = get_theme_default_font()
	resized.connect(queue_redraw)


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var plot := Rect2(LEFT, TOP, size.x - LEFT - 8.0, size.y - TOP - BOTTOM)
	_draw_legend(palette)
	var top_value: int = _nice_max()
	for i: int in GRID_LINES + 1:
		var t: float = float(i) / float(GRID_LINES)
		var y: float = plot.end.y - plot.size.y * t
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color(palette.primary, 0.12 if i > 0 else 0.5), 1.0)
		_text(str(roundi(top_value * t)), Vector2(plot.position.x - 6.0, y + 5.0), 14, palette.text_dim, HORIZONTAL_ALIGNMENT_RIGHT)
	var count: int = numbers.size()
	if count == 0:
		_text("SIN DATOS DE VUELO", plot.get_center() + Vector2(0.0, 6.0), 20, palette.text_dim, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var slot: float = plot.size.x / float(count)
	var bar: float = clampf(slot * 0.5, 4.0, 34.0)
	var thin: float = maxf(3.0, bar * 0.35)
	var label_every: int = maxi(1, ceili(float(count) / 16.0))
	for i: int in count:
		var x: float = plot.position.x + slot * (float(i) + 0.5)
		var grow: float = clampf(progress * float(count) * 0.6 - float(i) * 0.6 + 1.0, 0.0, 1.0)
		var kill_h: float = plot.size.y * float(kills[i]) / float(top_value) * grow
		var hit_h: float = plot.size.y * float(hits[i]) / float(top_value) * grow
		var kill_rect := Rect2(x - bar * 0.5 - thin * 0.5, plot.end.y - kill_h, bar, kill_h)
		var theme_id: StringName = themes[i] if i < themes.size() else &""
		_draw_segmented(kill_rect, MetaInk.floor_color(theme_id))
		if String(theme_id).begins_with("boss:"):
			var boss_id := StringName(String(theme_id).trim_prefix("boss:"))
			var side: float = clampf(slot * 1.1, 30.0, 70.0)
			MetaInk.sprite(self, MetaInk.threat_art(boss_id), Vector2(x, maxf(plot.position.y + side * 0.5, kill_rect.position.y - side * 0.5 - 16.0)), side, Color(1.0, 1.0, 1.0, grow))
		if i < items.size() and not items[i].is_empty():
			var item: ItemData = items[i][0]
			var mount: float = clampf(slot * 0.3, 8.0, 15.0)
			var spot := Vector2(x, plot.end.y + 46.0)
			ItemFrame.draw_slot(self, spot, mount, item.rarity, 0.4, grow, 1.0, false)
			ItemIcon.draw_item(self, item, spot, mount / 1.25)
			if items[i].size() > 1 and slot > 40.0:
				_text("+%d" % (items[i].size() - 1), spot + Vector2(mount + 3.0, 6.0), 14, palette.text_dim, HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(x + bar * 0.5 - thin * 0.5 + 2.0, plot.end.y - hit_h, thin, hit_h), Color(palette.danger, 0.85))
		var last: bool = i == count - 1
		if last and lost:
			var mark := Rect2(x - slot * 0.5 + 2.0, plot.position.y, slot - 4.0, plot.size.y)
			draw_rect(mark, Color(palette.danger, 0.08))
			draw_dashed_line(Vector2(x, plot.position.y), Vector2(x, plot.end.y), Color(palette.danger, 0.5), 1.0, 5.0)
		if grow >= 1.0 and kills[i] > 0 and bar >= 14.0:
			_text(str(kills[i]), Vector2(kill_rect.get_center().x, kill_rect.position.y - 4.0), 14, palette.text, HORIZONTAL_ALIGNMENT_CENTER)
		if i % label_every == 0 or last:
			_text("P%d" % numbers[i], Vector2(x, plot.end.y + 20.0), 15, palette.danger if last and lost else palette.text_dim, HORIZONTAL_ALIGNMENT_CENTER)


## A bar made of stacked LED blocks with a bright cap.
func _draw_segmented(rect: Rect2, color: Color) -> void:
	if rect.size.y <= 0.5:
		return
	draw_rect(rect, Color(color, 0.18))
	var y: float = rect.end.y
	while y > rect.position.y + 1.0:
		var h: float = minf(5.0, y - rect.position.y)
		draw_rect(Rect2(rect.position.x + 1.0, y - h, rect.size.x - 2.0, h - 1.0), Color(color, 0.75))
		y -= 6.0
	draw_rect(Rect2(rect.position.x - 1.0, rect.position.y - 2.0, rect.size.x + 2.0, 2.0), color.lightened(0.4))


func _draw_legend(palette: NeonPalette) -> void:
	var x: float = size.x - 8.0
	for entry: Array in [["Casco perdido (1 = %d)" % Balance.HULL_UNIT, palette.danger], ["Bajas (color de la temática)", palette.primary]]:
		var width: float = _font.get_string_size(entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x if _font != null else 60.0
		x -= width
		_text(entry[0], Vector2(x, 15.0), 15, palette.text_dim, HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(x - 16.0, 5.0, 10.0, 10.0), entry[1])
		x -= 32.0


## Top of the Y axis: the biggest value rounded up to a readable step.
func _nice_max() -> int:
	var top: int = 1
	for v: int in kills:
		top = maxi(top, v)
	for v: int in hits:
		top = maxi(top, v)
	for unit: int in [1, 2, 5, 10, 20, 25, 50, 100, 250, 500, 1000]:
		if unit * GRID_LINES >= top:
			return unit * GRID_LINES
	return ceili(float(top) / 1000.0) * 1000


func _text(text: String, at: Vector2, font_size: int, color: Color, align: HorizontalAlignment) -> void:
	if _font == null:
		return
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x: float = at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= width * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	draw_string(_font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
