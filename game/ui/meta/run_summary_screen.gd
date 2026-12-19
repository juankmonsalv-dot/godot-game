class_name RunSummaryScreen
extends CanvasLayer
## End-of-run summary over the frozen arena: why it ended, ship, stage, floor
## and time, the run's numbers (with this ship's new records marked), the
## items taken and the milestones reached. Accept or Esc emits `closed`.
## Built in code; works while the tree is paused.

signal closed()

const WIDTH: float = 760.0
const TITLES: Dictionary = {
	RunSummary.Reason.DEATH: "NAVE DESTRUIDA",
	RunSummary.Reason.KEY: "CLAVE HALLADA",
	RunSummary.Reason.VICTORY: "VICTORIA",
}

var _shown: bool = false
var _palette: NeonPalette
var _cells: Array[Control] = []


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_summary(summary: RunSummary) -> void:
	_shown = true
	_palette = NeonPalette.current()
	var root := Control.new()
	root.theme = NeonUi.hud_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(_palette.background, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var title_color: Color = _palette.danger if summary.reason == RunSummary.Reason.DEATH else _palette.heal
	var frame := PanelContainer.new()
	var style: StyleBoxFlat = NeonUi.panel_style(title_color, 0.9, 0)
	style.set_content_margin_all(22)
	frame.add_theme_stylebox_override(&"panel", style)
	center.add_child(frame)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(WIDTH, 0.0)
	box.add_theme_constant_override(&"separation", 10)
	frame.add_child(box)
	_add_label(box, TITLES.get(summary.reason, "FIN"), 52, title_color)
	_add_label(box, _subtitle(summary), 24, _palette.text_dim)
	box.add_child(_build_grid(summary))
	if not summary.bosses.is_empty():
		_add_label(box, "Jefes vencidos: %s" % ", ".join(summary.bosses), 22, _palette.secondary)
	if not summary.items.is_empty():
		_add_label(box, "Objetos (%d)" % summary.items.size(), 22, _palette.text_dim)
		var strip := ItemStrip.new()
		var columns: int = mini(summary.items.size(), floori(WIDTH / ItemStrip.SLOT))
		strip.custom_minimum_size = Vector2(columns * ItemStrip.SLOT, 0.0)
		strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(strip)
		strip.set_items(summary.items)
	for milestone: MilestoneData in summary.milestones:
		_add_label(box, "★ Milestone: %s" % milestone.title, 22, milestone.color)
	_add_label(box, "Enter: volver al menú", 20, Color(_palette.text, 0.5))
	NeonUi.pop_in(frame, 0.35)
	NeonUi.stagger_in(_cells, 0.05)


func is_open() -> bool:
	return _shown


func _unhandled_input(event: InputEvent) -> void:
	if not _shown:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_shown = false
		closed.emit()


func _subtitle(summary: RunSummary) -> String:
	var parts: PackedStringArray = []
	if summary.ship != null and summary.ship.display_name != "":
		parts.append(summary.ship.display_name)
	parts.append("Etapa %d" % summary.stage)
	parts.append("Piso %d" % summary.floor_number)
	parts.append("Tiempo %s" % summary.time_text())
	return " · ".join(parts)


func _build_grid(summary: RunSummary) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	var rows: Array = [
		["Enemigos", summary.kills, _palette.primary, summary.is_record(RunSummary.KILLS)],
		["Jefes", summary.bosses.size(), _palette.secondary, false],
		["Daño hecho", summary.damage_dealt, _palette.primary, summary.is_record(RunSummary.DAMAGE)],
		["Daño recibido", summary.damage_taken, _palette.danger, false],
		["Cartas jugadas", summary.cards_played, _palette.secondary, false],
		["Dinero", summary.money_earned, _palette.accent, false],
		["Minerales", summary.minerals_earned, _palette.accent, false],
		["Núcleos", summary.cores, _palette.secondary, false],
		["Piso", summary.floor_number, _palette.heal, summary.is_record(RunSummary.FLOOR)],
	]
	for row: Array in rows:
		grid.add_child(_stat_cell(row[0], row[1], row[2], row[3]))
	return grid


func _stat_cell(title: String, value: int, color: Color, record: bool) -> Control:
	var cell := PanelContainer.new()
	var style: StyleBoxFlat = NeonUi.panel_style(_palette.accent if record else color, 0.7 if record else 0.35, 0)
	style.set_content_margin_all(8)
	cell.add_theme_stylebox_override(&"panel", style)
	cell.custom_minimum_size = Vector2((WIDTH - 30.0) / 4.0, 0.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	cell.add_child(column)
	_add_label(column, title, 18, _palette.text_dim, 0.0)
	_add_label(column, str(value), 40, color, 0.0)
	_add_label(column, "¡Nuevo récord!" if record else " ", 16, _palette.accent, 0.0)
	_cells.append(cell)
	return cell


func _add_label(parent: Control, text: String, font_size: int, color: Color, width: float = WIDTH) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0.0)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)
