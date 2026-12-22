class_name ReportRecordBars
extends Control
## "This run vs the ship's record": one LED bar per stat. A beaten record
## turns gold. `progress` (0..1) fills the bars; tweened by the report.

const ROW_HEIGHT: float = 51.0

## Each row: [title, value, previous best, value text, best text, record].
var rows: Array = []
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	for i: int in rows.size():
		var row: Array = rows[i]
		var record: bool = row[5]
		var color: Color = palette.accent if record else palette.primary
		var y: float = float(i) * ROW_HEIGHT + 18.0
		MetaInk.text(self, Vector2(0.0, y), row[0], 19, palette.text_dim)
		var width: float = MetaInk.text(self, Vector2(size.x, y + 2.0), row[3], 26, color, HORIZONTAL_ALIGNMENT_RIGHT)
		var note: String = "¡récord!" if record else ("de %s" % row[4] if int(row[2]) > 0 else "")
		MetaInk.text(self, Vector2(size.x - width - 14.0, y), note, 15, Color(color, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
		var ratio: float = float(row[1]) / float(maxi(1, maxi(int(row[1]), int(row[2]))))
		MetaInk.leds(self, Rect2(0.0, y + 10.0, size.x, 9.0), ratio * progress, color)
