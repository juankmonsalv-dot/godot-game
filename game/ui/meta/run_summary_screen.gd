class_name RunSummaryScreen
extends CanvasLayer
## End-of-run summary as the ship's post-mission report, over the frozen arena:
## a header (why it ended, ship, stage, floor, time), the ship as a hologram,
## a bar chart floor by floor, this run vs the ship's records, punched log
## cards (combat, loot, bosses and milestones) and the hold (items taken).
## Accept or Esc emits `closed`. Built in code; works while the tree is paused.
## Pieces: ui/meta/run_report/.

signal closed()

const WIDTH: float = 1440.0
const SIDE_WIDTH: float = 380.0
const BODY_HEIGHT: float = 470.0
const TITLES: Dictionary = {
	RunSummary.Reason.DEATH: "NAVE DESTRUIDA",
	RunSummary.Reason.KEY: "CLAVE HALLADA",
	RunSummary.Reason.VICTORY: "VICTORIA",
}
const STATUS: Dictionary = {
	RunSummary.Reason.DEATH: "ESTADO: SEÑAL PERDIDA",
	RunSummary.Reason.KEY: "ESTADO: REGRESO A BASE",
	RunSummary.Reason.VICTORY: "ESTADO: MISIÓN CUMPLIDA",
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
	shade.color = Color(_palette.background, 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(WIDTH, 0.0)
	box.add_theme_constant_override(&"separation", 12)
	center.add_child(box)
	var lost: bool = summary.reason == RunSummary.Reason.DEATH
	var title_color: Color = _palette.danger if lost else _palette.heal
	box.add_child(_build_header(summary, title_color))
	var body := HBoxContainer.new()
	body.custom_minimum_size.y = BODY_HEIGHT
	body.add_theme_constant_override(&"separation", 12)
	box.add_child(body)
	body.add_child(_build_hologram(summary))
	body.add_child(_build_charts(summary, lost))
	body.add_child(_build_cards(summary))
	box.add_child(_build_hold(summary))
	_add_label(box, "[Enter] volver al menú", 20, Color(_palette.text, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	NeonUi.pop_in(box, 0.35)
	NeonUi.stagger_in(_cells, 0.08)


func is_open() -> bool:
	return _shown


func _unhandled_input(event: InputEvent) -> void:
	if not _shown:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_shown = false
		closed.emit()


func _build_header(summary: RunSummary, title_color: Color) -> Control:
	var panel := ReportPanel.new("BITÁCORA DE VUELO · REPORTE POST-MISIÓN", title_color)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	panel.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", -6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	_add_label(left, TITLES.get(summary.reason, "FIN"), 56, title_color)
	_add_label(left, STATUS.get(summary.reason, ""), 20, Color(title_color, 0.75))
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_END
	chips.add_theme_constant_override(&"separation", 10)
	chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chips)
	var ship_name: String = summary.ship.display_name if summary.ship != null and summary.ship.display_name != "" else "Nave"
	var ship_color: Color = summary.ship.color if summary.ship != null else _palette.primary
	chips.add_child(_chip("NAVE", ship_name, ship_color))
	chips.add_child(_chip("ETAPA", str(summary.stage), _palette.secondary))
	chips.add_child(_chip("PISO", str(summary.floor_number), _palette.heal))
	chips.add_child(_chip("TIEMPO", summary.time_text(), _palette.primary))
	_cells.append(panel)
	return panel


func _chip(key: String, value: String, color: Color) -> Control:
	var chip := PanelContainer.new()
	var style: StyleBoxFlat = NeonUi.panel_style(color, 0.6, 0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	chip.add_theme_stylebox_override(&"panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", -6)
	chip.add_child(column)
	_add_label(column, key, 15, _palette.text_dim, HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(column, value, 30, color, HORIZONTAL_ALIGNMENT_CENTER)
	return chip


func _build_hologram(summary: RunSummary) -> Control:
	var panel := ReportPanel.new("PROYECCIÓN DE LA NAVE", _palette.primary)
	panel.custom_minimum_size.x = SIDE_WIDTH
	var column := VBoxContainer.new()
	panel.add_child(column)
	var holo := ReportHologram.new()
	holo.ship = summary.ship
	holo.holo_color = Color(_palette.primary, 1.0).lightened(0.2)
	holo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(holo)
	_add_label(column, _route_text(summary), 19, _palette.text_dim, HORIZONTAL_ALIGNMENT_CENTER)
	_cells.append(panel)
	return panel


## "Etapa 1 > 2 > 3" with the reached stage bright.
func _route_text(summary: RunSummary) -> String:
	var parts: PackedStringArray = []
	for stage: int in range(summary.start_stage, maxi(summary.stage, summary.start_stage) + 1):
		parts.append("E%d" % stage)
	return "RUTA  " + "  >  ".join(parts) + "   ·   %d pisos" % maxi(summary.floor_numbers.size(), 1)


func _build_charts(summary: RunSummary, lost: bool) -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 12)
	var chart_panel := ReportPanel.new("TELEMETRÍA POR PISO", _palette.primary)
	chart_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(chart_panel)
	var chart := ReportFloorChart.new()
	chart.numbers = summary.floor_numbers
	chart.kills = summary.floor_kills
	chart.hits = summary.floor_damage_taken
	chart.lost = lost
	chart_panel.add_child(chart)
	var record_panel := ReportPanel.new("RENDIMIENTO VS RÉCORD DE LA NAVE", _palette.accent)
	column.add_child(record_panel)
	var bars := ReportRecordBars.new()
	bars.rows = [
		["Piso", summary.floor_number, summary.best_before(RunSummary.FLOOR), _palette.heal, summary.is_record(RunSummary.FLOOR)],
		["Enemigos", summary.kills, summary.best_before(RunSummary.KILLS), _palette.primary, summary.is_record(RunSummary.KILLS)],
		["Daño hecho", summary.damage_dealt, summary.best_before(RunSummary.DAMAGE), _palette.secondary, summary.is_record(RunSummary.DAMAGE)],
	]
	record_panel.add_child(bars)
	_cells.append(chart_panel)
	_cells.append(record_panel)
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(chart, "progress", 1.0, 1.1).set_delay(0.3)
	tween.tween_property(bars, "progress", 1.0, 0.9).set_delay(0.6)
	return column


func _build_cards(summary: RunSummary) -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = SIDE_WIDTH
	column.add_theme_constant_override(&"separation", 10)
	var combat := ReportCard.new("Registro de combate", _palette.primary, [
		["Enemigos destruidos", str(summary.kills), _palette.primary],
		["Daño hecho", str(summary.damage_dealt), _palette.primary],
		["Casco perdido", str(summary.damage_taken), _palette.danger],
		["Cartas jugadas", str(summary.cards_played), _palette.secondary],
	], "combat")
	column.add_child(combat)
	var loot := ReportCard.new("Registro de botín", _palette.accent, [
		["Dinero", str(summary.money_earned), _palette.accent],
		["Minerales", str(summary.minerals_earned), _palette.accent],
		["Núcleos", str(summary.cores), _palette.secondary],
	], "loot")
	column.add_child(loot)
	var log_lines: Array = []
	for boss: String in summary.bosses:
		log_lines.append(["Jefe vencido", boss, _palette.secondary])
	for milestone: MilestoneData in summary.milestones:
		log_lines.append(["★ Milestone", milestone.title, milestone.color])
	if log_lines.is_empty():
		log_lines.append(["Jefes vencidos", "0", _palette.text_dim])
	var feats := ReportCard.new("Hitos de la misión", _palette.secondary, log_lines.slice(0, 4), "feats")
	column.add_child(feats)
	for card: Control in [combat, loot, feats]:
		_cells.append(card)
	return column


func _build_hold(summary: RunSummary) -> Control:
	var panel := ReportPanel.new("BODEGA · OBJETOS (%d)" % summary.items.size(), _palette.secondary)
	if summary.items.is_empty():
		_add_label(panel, "Bodega vacía", 20, _palette.text_dim, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var strip := ItemStrip.new()
		var columns: int = mini(summary.items.size(), floori((WIDTH - 40.0) / ItemStrip.SLOT))
		strip.custom_minimum_size = Vector2(columns * ItemStrip.SLOT, 0.0)
		strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		panel.add_child(strip)
		strip.set_items(summary.items)
	_cells.append(panel)
	return panel


func _add_label(parent: Control, text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)
