class_name ReportKiller
extends Control
## Who shot the ship down, projected in red: its sprite, name, what it does and
## a tip for next time.

var killer: StringName = &""
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var middle: float = size.x * 0.5
	var texts: Array = CodexNotes.texts(killer)
	MetaInk.cone(self, Vector2(middle, 236.0), 280.0, 226.0, palette.danger)
	MetaInk.sprite(self, MetaInk.threat_art(killer), Vector2(middle, 112.0 + sin(_time * 1.6) * 5.0), 180.0)
	MetaInk.text_fit(self, Vector2(middle, 294.0), MetaInk.threat_name(killer).to_upper(), 38,
			MetaInk.threat_color(killer), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var height: float = MetaInk.paragraph(self, Vector2(0.0, 319.0), texts[0], 18, palette.text_dim, size.x, 2)
	var y: float = 319.0 + height + 2.0
	draw_line(Vector2(0.0, y - 10.0), Vector2(size.x, y - 10.0), Color(palette.danger, 0.3), 1.0)
	MetaInk.text(self, Vector2(0.0, y + 10.0), "CONSEJO", 16, palette.accent)
	MetaInk.paragraph(self, Vector2(0.0, y + 31.0), texts[1], 18, palette.text, size.x, 2)
