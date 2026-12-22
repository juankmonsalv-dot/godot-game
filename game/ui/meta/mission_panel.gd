class_name MissionPanel
extends VBoxContainer
## Top-right of the main menu: Núcleos owned and today's 3 missions with their
## progress. Pays finished missions when it opens (MissionBoard.check).
## Built in code; reads the Profile autoload (nothing shown without it).

const CYAN: Color = Color(0.5, 0.95, 1.0)
const DONE: Color = Color(0.5, 1.0, 0.6)
const WIDTH: float = 330.0

var catalog: MissionCatalog
var _profile: Node
var _cores_label: Label
var _rows: VBoxContainer


func _ready() -> void:
	name = "MissionPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 6)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -WIDTH - 36.0
	offset_right = -36.0
	offset_top = 30.0
	custom_minimum_size = Vector2(WIDTH, 0.0)
	_profile = get_node_or_null(^"/root/Profile")
	if _profile == null:
		return
	if catalog == null and ResourceLoader.exists(MissionBoard.CATALOG_PATH):
		catalog = load(MissionBoard.CATALOG_PATH) as MissionCatalog
	_cores_label = _label("", 28, CYAN)
	add_child(_cores_label)
	add_child(_label("MISIONES DE HOY", 17, Color(1, 1, 1, 0.55)))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override(&"separation", 2)
	add_child(_rows)
	_profile.cores_changed.connect(_on_cores_changed.unbind(1))
	_profile.profile_reset.connect(refresh)
	if not MissionBoard.check(_profile, catalog).is_empty():
		_profile.save_profile()
	refresh()


## Reads the profile again (after a reset or a debug button).
func refresh() -> void:
	if _profile == null:
		return
	_on_cores_changed()
	for child: Node in _rows.get_children():
		child.queue_free()
	for entry: Variant in MissionBoard.refresh(_profile, catalog):
		var mission: MissionData = catalog.get_mission(StringName(str(entry.get("id", "")))) if catalog != null else null
		if mission == null:
			continue
		var done: bool = bool(entry.get("done", false))
		var text: String = "✓ %s  (+%d)" % [mission.get_text(), mission.cores] if done else \
				"%s  %d/%d  (+%d)" % [mission.get_text(), MissionBoard.progress(_profile, mission, entry),
				mission.amount, mission.cores]
		_rows.add_child(_label(text, 17, DONE if done else Color(1, 1, 1, 0.85)))
		_rows.add_child(_bar(1.0 if done else float(MissionBoard.progress(_profile, mission, entry)) / maxf(1.0, mission.amount), done))


func get_row_texts() -> Array[String]:
	var texts: Array[String] = []
	for child: Node in _rows.get_children():
		if child is Label and not child.is_queued_for_deletion():
			texts.append((child as Label).text)
	return texts


## Progress of a mission in ten cells.
func _bar(value: float, done: bool) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(WIDTH, 9.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		var cell: float = WIDTH / 20.0
		for i: int in 20:
			var on: bool = float(i) < value * 20.0
			bar.draw_rect(Rect2(i * cell, 1.0, cell - 3.0, 5.0),
					(DONE if done else CYAN) if on else Color(0.35, 0.45, 0.65, 0.35)))
	return bar


func _on_cores_changed() -> void:
	_cores_label.text = "◆ %d Núcleos" % int(_profile.call(&"get_cores"))


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH, 0.0)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override(&"outline_size", 5)
	return label
