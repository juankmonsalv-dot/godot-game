class_name ReportGains
extends Control
## What stays in the profile after the run: Núcleos, milestones and new codex pages.

const MAX_ICONS: int = 7

var summary: RunSummary


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	MetaInk.text(self, Vector2(0.0, 24.0), "+%d Núcleos" % summary.cores, 30, palette.secondary)
	if summary.threat_opened > 0:
		MetaInk.text(self, Vector2(size.x - 172.0, 24.0), "¡Amenaza %d abierta!" % summary.threat_opened, 18,
				ThreatLevels.color_of(summary.threat_opened))
	var y: float = 48.0
	if summary.milestones.is_empty():
		MetaInk.text(self, Vector2(0.0, y), "Sin milestones esta vez", 18, palette.text_dim)
	else:
		var more: String = "" if summary.milestones.size() == 1 else "  +%d" % (summary.milestones.size() - 1)
		MetaInk.text_fit(self, Vector2(0.0, y), "★ %s%s" % [summary.milestones[0].title, more], 20, summary.milestones[0].color, size.x)
	y += 24.0
	var count: int = summary.new_entries.size()
	if count == 0:
		MetaInk.text(self, Vector2(0.0, y), "Codex: nada nuevo", 18, palette.text_dim)
		return
	MetaInk.text(self, Vector2(0.0, y), "Codex: %d %s" % [count, "entrada nueva" if count == 1 else "entradas nuevas"], 20, palette.text)
	var x: float = 20.0
	for entry: Array in summary.new_entries.slice(0, MAX_ICONS):
		for known: Dictionary in CodexCatalog.get_entries(entry[0]):
			if known["id"] == entry[1]:
				CodexIcon.draw_entry(self, known, Vector2(x, y + 26.0), 40.0)
				x += 46.0
				break
