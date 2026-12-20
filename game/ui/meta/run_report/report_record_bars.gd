class_name ReportRecordBars
extends Control
## "This run vs the ship's record": one horizontal LED bar per stat, with a
## marker at the old record. A beaten record lights the row in gold.
## `progress` (0..1) fills the bars; tweened by the report.

const ROW_HEIGHT: float = 42.0
const LABEL_WIDTH: float = 130.0
const VALUE_WIDTH: float = 150.0
const SEGMENT: float = 9.0

## Each row: [title, value, previous best, color, record].
var rows: Array = []
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	resized.connect(queue_redraw)
	custom_minimum_size.y = ROW_HEIGHT * maxf(1.0, float(rows.size()))


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var track_x: float = LABEL_WIDTH
	var track_w: float = maxf(40.0, size.x - LABEL_WIDTH - VALUE_WIDTH)
	for i: int in rows.size():
		var row: Array = rows[i]
		var value: int = row[1]
		var best: int = row[2]
		var record: bool = row[4]
		var color: Color = palette.accent if record else row[3]
		var y: float = float(i) * ROW_HEIGHT + 8.0
		_text(String(row[0]).to_upper(), Vector2(0.0, y + 17.0), 17, palette.text_dim)
		var scale_max: float = float(maxi(1, maxi(value, best)))
		var track := Rect2(track_x, y + 2.0, track_w, 18.0)
		draw_rect(track, Color(color, 0.08))
		var segments: int = int(track_w / SEGMENT)
		var lit: int = roundi(float(segments) * float(value) / scale_max * progress)
		for s: int in segments:
			var on: bool = s < lit
			draw_rect(Rect2(track.position.x + float(s) * SEGMENT + 1.0, track.position.y + 2.0, SEGMENT - 3.0, track.size.y - 4.0), Color(color, 0.9) if on else Color(color, 0.1))
		if best > 0:
			var bx: float = track.position.x + track_w * float(best) / scale_max
			draw_line(Vector2(bx, track.position.y - 5.0), Vector2(bx, track.end.y + 5.0), palette.text, 2.0)
			_text("récord %d" % best, Vector2(minf(bx + 4.0, track.end.x - 70.0), track.end.y + 15.0), 13, Color(palette.text, 0.55))
		var shown: int = roundi(float(value) * progress)
		_text(str(shown), Vector2(track.end.x + 12.0, y + 19.0), 24, color)
		if record and progress >= 1.0:
			_text("¡RÉCORD!", Vector2(track.end.x + 72.0, y + 18.0), 16, palette.accent)


func _text(text: String, at: Vector2, font_size: int, color: Color) -> void:
	if _font != null:
		draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
