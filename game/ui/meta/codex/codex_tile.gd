class_name CodexTile
extends Button
## One square of the codex grid: the entry's art in its colour, three mastery
## marks and a dot while its page has not been opened. Unseen = silhouette.

const SIDE: float = 78.0
## Tabs with few entries (bosses, ships) use these.
const BIG_SIDE: float = 180.0
const MARKS: int = 3
const UNSEEN_TINT := Color(0.13, 0.18, 0.34)

var entry: Dictionary = {}
var seen: bool = false
var is_new: bool = false:
	set(value):
		is_new = value
		queue_redraw()
var mastery: int = 0
var selected: bool = false:
	set(value):
		selected = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var empty := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(state, empty)


func set_entry(new_entry: Dictionary, profile: Node) -> void:
	entry = new_entry
	seen = CodexCatalog.is_seen(profile, entry["kind"], entry["id"])
	is_new = CodexCatalog.is_new(profile, entry["kind"], entry["id"])
	mastery = CodexCatalog.mastery(entry["kind"], CodexCatalog.uses(profile, entry))
	tooltip_text = entry["name"] if seen else "???"


func _draw() -> void:
	if entry.is_empty():
		return
	var color: Color = CodexCatalog.color_of(entry)
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(color.darkened(0.82), 0.92 if seen else 0.3))
	draw_rect(rect, color if selected else Color(color, 0.4 if seen else 0.16), false, 3.0 if selected else 1.0)
	if not seen:
		if entry["kind"] == CodexCatalog.ITEM or entry["kind"] == CodexCatalog.CARD:
			MetaInk.text(self, size * 0.5 + Vector2(0.0, 13.0), "?", 40, UNSEEN_TINT.lightened(0.15), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			CodexIcon.draw_entry(self, entry, size * 0.5, size.x, UNSEEN_TINT)
		return
	CodexIcon.draw_entry(self, entry, size * 0.5 - Vector2(0.0, 3.0), size.x)
	for i: int in MARKS:
		draw_rect(Rect2(5.0 + i * 9.0, size.y - 9.0, 6.0, 5.0), NeonPalette.current().accent if i < mastery else Color(1.0, 1.0, 1.0, 0.16))
	if is_new:
		draw_rect(Rect2(size.x - 14.0, 5.0, 9.0, 9.0), NeonPalette.current().heal)
