class_name RunSummaryScreen
extends CanvasLayer
## End-of-run summary as the ship's post-mission report, over the frozen arena
## (Juan, 2026-12-21: "cabina ampliada"): who shot the ship down and how to
## avoid it, the floors as a chart, the most destroyed enemies, this run vs the
## ship's records, what stays in the profile and the final build. The folded
## map button (or M) opens the second sheet, FlightMap.
## "Volver al menú" (Enter, Esc) emits `closed`; "Otra partida" (R) emits
## `restart_requested`; C opens the codex. Built in code; works while paused.
## Pieces: ui/meta/run_report/.

signal closed()
signal restart_requested()

const SHEET := Vector2(1600.0, 900.0)
const TITLES: Dictionary = {
	RunSummary.Reason.DEATH: "NAVE DESTRUIDA",
	RunSummary.Reason.KEY: "CLAVE HALLADA",
	RunSummary.Reason.VICTORY: "VICTORIA",
}
## Keys and taps from the heat of the fight do not close the report this soon.
const KEY_GUARD_MS: int = 600
const CHART_TIME: float = 1.3
const RECORD_DELAY: float = 1.2
const STAMP_DELAY: float = 2.6

var _shown: bool = false
var _opened_at: int = 0
var _palette: NeonPalette
var _summary: RunSummary
var _sheet: Control
var _map: FlightMap
var _codex: CodexScreen
var _menu_button: Button
var _panels: Array[Control] = []


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(MilestoneNotice.MUTE_GROUP)  # the report lists the milestones itself


func show_summary(summary: RunSummary) -> void:
	_shown = true
	_opened_at = Time.get_ticks_msec()
	_summary = summary
	_palette = NeonPalette.current()
	var root := Control.new()
	root.theme = NeonUi.hud_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(_palette.background, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	_sheet = Control.new()
	_sheet.custom_minimum_size = SHEET
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_sheet.offset_left = -SHEET.x * 0.5
	_sheet.offset_right = SHEET.x * 0.5
	_sheet.offset_top = -SHEET.y * 0.5
	_sheet.offset_bottom = SHEET.y * 0.5
	root.add_child(_sheet)
	# Shot down past a win: the title says victory, the rest shows the crash.
	var lost: bool = summary.reason == RunSummary.Reason.DEATH or summary.killer != &""
	var rank: ReportRank = _build_header(summary.reason == RunSummary.Reason.DEATH)
	_build_left(lost)
	var chart: ReportFloorChart = _build_chart(lost)
	_build_trophies()
	var bars: ReportRecordBars = _build_records()
	var gains := ReportGains.new()
	gains.summary = summary
	_place(gains, Rect2(1170, 488, 370, 174), "GANADO PARA SIEMPRE", _palette.heal)
	var build := ReportBuild.new()
	build.set_build(summary.items, summary.deck)
	_place(build, Rect2(60, 674, 1480, 146), "TU CONSTRUCCIÓN · %d OBJETOS Y %d CARTAS" % [summary.items.size(), summary.deck.size()], _palette.primary)
	_build_buttons()
	_map = FlightMap.new()
	_map.closed.connect(_menu_button.grab_focus)
	root.add_child(_map)
	NeonUi.stagger_in(_panels, 0.07)
	_play_intro(chart, bars, rank)


func is_open() -> bool:
	return _shown


func open_map() -> void:
	_map.open(_summary)


func is_map_open() -> bool:
	return _map != null and _map.visible


func open_codex() -> void:
	if _codex == null:
		_codex = CodexScreen.new()
		_sheet.get_parent().add_child(_codex)
		_codex.closed.connect(_menu_button.grab_focus)
	if _summary.killer != &"":
		_codex.open_entry(_summary.killer)
	else:
		_codex.open()


func _unhandled_input(event: InputEvent) -> void:
	if not _shown or is_map_open() or (_codex != null and _codex.visible):
		return
	var key: InputEventKey = event as InputEventKey
	if Time.get_ticks_msec() - _opened_at < KEY_GUARD_MS:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave(closed)
	elif key != null and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_M:
				open_map()
			KEY_R:
				_leave(restart_requested)
			KEY_C:
				open_codex()
			_:
				return
		get_viewport().set_input_as_handled()


## The exit buttons sit under the aiming thumb: a tap still meant for the
## fight must not skip the report.
func _on_exit_pressed(exit: Signal) -> void:
	if Time.get_ticks_msec() - _opened_at >= KEY_GUARD_MS:
		_leave(exit)


func _leave(exit: Signal) -> void:
	if not _shown:
		return
	_shown = false
	exit.emit()


## Puts `content` in a titled report panel. `rect` includes the title tab.
func _place(content: Control, rect: Rect2, title: String, color: Color) -> void:
	var panel := ReportPanel.new(title, color)
	panel.position = rect.position
	panel.size = rect.size
	_sheet.add_child(panel)
	panel.add_child(content)
	_panels.append(panel)


func _build_header(lost: bool) -> ReportRank:
	var color: Color = _palette.danger if lost else _palette.heal
	var row := Control.new()
	_place(row, Rect2(60, 20, 1480, 130), "BITÁCORA DE VUELO · REPORTE POST-MISIÓN", color)
	_label(row, Vector2(8.0, -12.0), "FINAL VERDADERO" if _summary.true_ending else TITLES.get(_summary.reason, "FIN"), 60, color)
	if _summary.depth > 0:
		_label(row, Vector2(600.0 if _summary.true_ending else 330.0, 8.0), "PROFUNDIDAD %d" % _summary.depth, 32, _palette.secondary)
	var place: String = "Piso %d · %s" % [_summary.floor_number,
			"Etapa %d de 3" % _summary.stage if _summary.stage <= 3 else "Más allá de la grieta"]
	if _summary.depth > 0:
		place = "Piso %d · Sin fin" % _summary.floor_number
	if _summary.threat_level > 0:
		place += " · Amenaza %d" % _summary.threat_level
	var last_theme: EnemyTheme = null
	if not _summary.floor_themes.is_empty():
		last_theme = ThemeCatalog.get_theme(_summary.floor_themes[-1])
	if last_theme != null:
		place += " · " + last_theme.display_name
	_label(row, Vector2(10.0, 54.0), place, 21, Color(color, 0.85))
	var ship: ShipData = _summary.ship
	var readouts := ReportReadouts.new()
	readouts.entries = [
		["NAVE", (ship.display_name if ship != null and ship.display_name != "" else "Nave").to_upper(), ship.color if ship != null else _palette.primary, 0, 0],
		["TIEMPO", _summary.time_text(), _palette.primary, 0, 0],
		["PUNTAJE", MetaInk.number(_summary.score()), _palette.accent, 0, 0],
	]
	row.add_child(readouts)
	readouts.position = Vector2(1230.0 - readouts.custom_minimum_size.x, 4.0)
	readouts.size = readouts.custom_minimum_size
	var best: int = _summary.best_before(RunSummary.SCORE)
	_label(row, Vector2(1246.0, 8.0), "RANGO", 17, _palette.text_dim)
	_label(row, Vector2(1246.0, 34.0), "Mejor: %s" % (RunSummary.rank_for(best) if best > 0 else "-"), 17, _palette.accent)
	var rank := ReportRank.new()
	rank.letter = _summary.rank()
	rank.position = Vector2(1346.0, -12.0)
	rank.size = Vector2(98.0, 98.0)
	row.add_child(rank)
	return rank


## What ended the run, or the ship itself when it made it (or nobody knows).
func _build_left(lost: bool) -> void:
	var rect := Rect2(60, 164, 350, 498)
	if lost and _summary.killer != &"":
		var killer := ReportKiller.new()
		killer.killer = _summary.killer
		_place(killer, rect, "DERRIBADO POR", _palette.danger)
		return
	var holo := ReportHologram.new()
	holo.ship = _summary.ship
	holo.holo_color = Color(_palette.primary, 1.0).lightened(0.2)
	_place(holo, rect, "PROYECCIÓN DE LA NAVE", _palette.primary)


func _build_chart(lost: bool) -> ReportFloorChart:
	var chart := ReportFloorChart.new()
	chart.numbers = _summary.floor_numbers
	chart.kills = _summary.floor_kills
	chart.hits = _hull_blocks(_summary.floor_damage_taken)
	chart.themes = _summary.floor_themes
	chart.items = _summary.floor_items
	chart.lost = lost
	_place(chart, Rect2(430, 164, 720, 312), "TELEMETRÍA POR PISO", _palette.primary)
	return chart


func _build_trophies() -> void:
	var trophies := ReportTrophies.new()
	trophies.rows = _summary.top_kills(ReportTrophies.SHOWN)
	_place(trophies, Rect2(430, 488, 720, 174), "MÁS CAZADOS · %d EN TOTAL" % _summary.kills, _palette.secondary)


func _build_records() -> ReportRecordBars:
	var bars := ReportRecordBars.new()
	var streak: int = int(_summary.longest_streak)
	var reach: Array = ["Piso", _summary.floor_number, RunSummary.FLOOR]
	if _summary.depth > 0:
		reach = ["Profundidad", _summary.depth, RunSummary.DEPTH]
	for row: Array in [reach, ["Enemigos", _summary.kills, RunSummary.KILLS],
			["Daño hecho", _summary.damage_dealt, RunSummary.DAMAGE], ["Mejor golpe", _summary.best_hit, RunSummary.BEST_HIT],
			["Racha sin daño", streak, RunSummary.STREAK]]:
		var best: int = _summary.best_before(row[2])
		var is_time: bool = row[2] == RunSummary.STREAK
		bars.rows.append([row[0], row[1], best, MetaInk.clock(row[1]) if is_time else MetaInk.number(row[1]),
				MetaInk.clock(best) if is_time else MetaInk.number(best), _summary.is_record(row[2])])
	_place(bars, Rect2(1170, 164, 370, 312), "CONTRA TU RÉCORD", _palette.accent)
	return bars


func _build_buttons() -> void:
	var map_button := MapButton.new()
	map_button.position = Vector2(60.0, 824.0)
	map_button.size = map_button.custom_minimum_size
	map_button.pressed.connect(open_map)
	_sheet.add_child(map_button)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.position = Vector2(560.0, 836.0)
	row.size = Vector2(980.0, 48.0)
	_sheet.add_child(row)
	var codex: Button = _button(row, "Ver en el codex (C)" if _summary.killer != &"" else "Codex (C)", _palette.secondary)
	codex.pressed.connect(open_codex)
	_button(row, "Otra partida (R)", _palette.accent).pressed.connect(_on_exit_pressed.bind(restart_requested))
	_menu_button = _button(row, "Volver al menú (Enter)", _palette.primary)
	_menu_button.pressed.connect(_on_exit_pressed.bind(closed))
	create_tween().tween_callback(_menu_button.grab_focus).set_delay(KEY_GUARD_MS / 1000.0)


## Bars grow, records fill and the grade is stamped, each with its sound.
func _play_intro(chart: ReportFloorChart, bars: ReportRecordBars, rank: ReportRank) -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(chart, "progress", 1.0, CHART_TIME).set_delay(0.3)
	tween.tween_property(bars, "progress", 1.0, 1.1).set_delay(RECORD_DELAY).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var ticks: int = clampi(_summary.floor_numbers.size(), 1, 16)
	for i: int in ticks:
		tween.tween_callback(Sfx.play.bind(&"report_tick", 0.0, 0.9 + 0.02 * i)).set_delay(0.3 + CHART_TIME * float(i) / float(ticks))
	tween.tween_callback(Sfx.play.bind(&"report_bars")).set_delay(RECORD_DELAY + 0.1)
	tween.tween_property(rank, "stamp", 1.0, 0.16).set_delay(STAMP_DELAY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(Sfx.play.bind(&"report_stamp")).set_delay(STAMP_DELAY + 0.13)


func _button(parent: Control, text: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(256.0, 48.0)
	button.add_theme_font_size_override(&"font_size", 22)
	button.add_theme_stylebox_override(&"normal", NeonUi.panel_style(color, 0.4, 0))
	button.add_theme_stylebox_override(&"hover", NeonUi.panel_style(color, 0.9, 0))
	button.add_theme_stylebox_override(&"pressed", NeonUi.panel_style(color, 1.0, 0))
	button.add_theme_stylebox_override(&"focus", NeonUi.panel_style(color, 1.0, 0))
	parent.add_child(button)
	return button


func _label(parent: Control, at: Vector2, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)


## The chart shares its axis with the kills: hull lost goes in blocks, not points.
static func _hull_blocks(lost: PackedInt32Array) -> PackedInt32Array:
	var blocks := PackedInt32Array()
	for amount: int in lost:
		blocks.append(ceili(float(amount) / float(Balance.HULL_UNIT)))
	return blocks
