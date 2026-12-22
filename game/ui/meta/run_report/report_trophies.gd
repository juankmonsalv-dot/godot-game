class_name ReportTrophies
extends Control
## The enemies destroyed the most in the run: sprite, count and name.

const SHOWN: int = 6

## RunSummary.top_kills(): [id, kills].
var rows: Array[Array] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	if rows.is_empty():
		MetaInk.text(self, size * 0.5, "Ninguno esta vez", 22, palette.text_dim, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var slot: float = size.x / float(SHOWN)
	for i: int in mini(rows.size(), SHOWN):
		var id: StringName = rows[i][0]
		var x: float = slot * (float(i) + 0.5)
		MetaInk.sprite(self, MetaInk.threat_art(id), Vector2(x, 36.0), 78.0)
		MetaInk.text(self, Vector2(x, 98.0), "×%d" % rows[i][1], 26, palette.text, HORIZONTAL_ALIGNMENT_CENTER)
		MetaInk.text_fit(self, Vector2(x, 117.0), MetaInk.threat_name(id), 15, MetaInk.threat_color(id), slot - 6.0, HORIZONTAL_ALIGNMENT_CENTER)
