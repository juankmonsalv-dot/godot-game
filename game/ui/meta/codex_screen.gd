class_name CodexScreen
extends Control
## The codex as a hangar terminal (Juan, 2026-12-21), opened from its beacon on
## the main menu or from the end-of-run report: tabs for enemies, bosses,
## items, cards and ships, tiles grouped by theme, rarity or type, and the
## chosen entry's page (CodexDossier) with a button to its technical plan
## (CodexPlan). Entries the profile has not seen are silhouettes named "???"
## (Juan, 2026-12-18). Esc or "Volver" emits `closed`. Built in code.
## Pieces: ui/meta/codex/.

signal closed()

const TAB_NAMES: Dictionary = {
	CodexCatalog.ENEMY: "Enemigos",
	CodexCatalog.BOSS: "Jefes",
	CodexCatalog.ITEM: "Objetos",
	CodexCatalog.CARD: "Cartas",
	CodexCatalog.SHIP: "Naves",
}
const GAP: int = 6
const BIG_TILES_UP_TO: int = 15
const PAGE_WIDTH: float = 460.0

var current_kind: StringName = CodexCatalog.ENEMY
var only_missing: bool = false
var _profile: Node
var _palette: NeonPalette
var _tabs: Dictionary = {}
var _tiles: Array[CodexTile] = []
var _groups: HFlowContainer
var _scroll: ScrollContainer
var _page: ReportPanel
var _dossier: CodexDossier
var _plan_button: PlanButton
var _plan: CodexPlan
var _progress: Label
var _progress_bar: Control
var _missing_button: Button
var _current: Dictionary = {}
var _seen_ratio: float = 0.0


func _ready() -> void:
	_profile = get_node_or_null(^"/root/Profile")
	_palette = NeonPalette.current()
	theme = NeonUi.hud_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


func open() -> void:
	show()
	_refresh_tabs()
	show_kind(current_kind)
	Sfx.play(&"codex_open")


## Opens on the page of one enemy or boss (the report's "Ver en el codex").
func open_entry(id: StringName) -> void:
	var entry: Dictionary = CodexCatalog.find(id)
	if not entry.is_empty():
		current_kind = entry["kind"]
	open()
	await get_tree().process_frame
	for tile: CodexTile in _tiles:
		if tile.entry["id"] == id:
			tile.grab_focus()


func close() -> void:
	if _profile != null:
		_profile.save_if_dirty()  # pages opened for the first time
	hide()
	closed.emit()


## Fills the terminal with one kind's groups and selects the first tile.
func show_kind(kind: StringName) -> void:
	current_kind = kind
	for key: StringName in _tabs:
		(_tabs[key] as Button).set_pressed_no_signal(key == kind)
	for child: Node in _groups.get_children():
		child.queue_free()
	_tiles.clear()
	for group: Dictionary in _grouped(kind):
		_add_group(group)
	_scroll.scroll_vertical = 0
	if _tiles.is_empty():
		_dossier.entry = {}
		_dossier.queue_redraw()
		_plan_button.hide()
	else:
		_select(_tiles[0], false)
		_focus_first.call_deferred()


## Once the new tiles are laid out (before that, focusing scrolls to a wrong place).
func _focus_first() -> void:
	await get_tree().process_frame
	if not is_plan_open() and not _tiles.is_empty() and not _tiles.has(get_viewport().gui_get_focus_owner()):
		_tiles[0].grab_focus()
		_scroll.scroll_vertical = 0


## Tiles of the current tab (tests).
func get_tiles() -> Array[Button]:
	var list: Array[Button] = []
	list.assign(_tiles)
	return list


func get_detail_name() -> String:
	if _current.is_empty():
		return ""
	return _current["name"] if _dossier.seen else "???"


func open_plan() -> void:
	if not _current.is_empty() and CodexPlan.has_plan(_current["kind"]):
		var list: Array[Dictionary] = []
		for tile: CodexTile in _tiles:
			list.append(tile.entry)
		_plan.open(list, _current)


func is_plan_open() -> bool:
	return _plan.visible


func _unhandled_input(event: InputEvent) -> void:
	if not visible or is_plan_open():
		return
	var key: InputEventKey = event as InputEventKey
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif key != null and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_Q:
				_step_tab(-1)
			KEY_E:
				_step_tab(1)
			KEY_F:
				_missing_button.button_pressed = not _missing_button.button_pressed
			KEY_P:
				open_plan()
			_:
				return
		get_viewport().set_input_as_handled()


func _step_tab(by: int) -> void:
	show_kind(CodexCatalog.KINDS[posmod(CodexCatalog.KINDS.find(current_kind) + by, CodexCatalog.KINDS.size())])
	Sfx.play(&"codex_open", -6.0)


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(_palette.background, 0.96)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 24)
	margin.add_child(body)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 12)
	body.add_child(column)
	column.add_child(_build_header())
	column.add_child(_build_tabs())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	column.add_child(_scroll)
	_groups = HFlowContainer.new()
	_groups.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_groups.add_theme_constant_override(&"h_separation", 20)
	_groups.add_theme_constant_override(&"v_separation", 12)
	_scroll.add_child(_groups)
	column.add_child(_build_footer())
	_page = ReportPanel.new("FICHA", _palette.primary)
	_page.custom_minimum_size.x = PAGE_WIDTH
	body.add_child(_page)
	var page_column := VBoxContainer.new()
	page_column.add_theme_constant_override(&"separation", 8)
	_page.add_child(page_column)
	_dossier = CodexDossier.new()
	_dossier.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_column.add_child(_dossier)
	_plan_button = PlanButton.new()
	_plan_button.pressed.connect(open_plan)
	page_column.add_child(_plan_button)
	_plan = CodexPlan.new()
	_plan.closed.connect(_on_plan_closed)
	add_child(_plan)


func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	var title := Label.new()
	title.text = "CODEX"
	title.add_theme_font_size_override(&"font_size", 56)
	title.add_theme_color_override(&"font_color", _palette.primary)
	row.add_child(title)
	_progress = Label.new()
	_progress.add_theme_font_size_override(&"font_size", 22)
	_progress.add_theme_color_override(&"font_color", _palette.text_dim)
	row.add_child(_progress)
	_progress_bar = Control.new()
	_progress_bar.custom_minimum_size = Vector2(340.0, 14.0)
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_progress_bar.draw.connect(func() -> void:
		MetaInk.leds(_progress_bar, Rect2(Vector2.ZERO, _progress_bar.size), _seen_ratio, _palette.primary))
	row.add_child(_progress_bar)
	return row


func _build_tabs() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	for kind: StringName in CodexCatalog.KINDS:
		var tab: Button = _flat_button("", _palette.primary)
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(show_kind.bind(kind))
		row.add_child(tab)
		_tabs[kind] = tab
	return row


func _build_footer() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	_missing_button = _flat_button("Solo lo que falta (F)", _palette.accent)
	_missing_button.toggle_mode = true
	_missing_button.focus_mode = Control.FOCUS_NONE
	_missing_button.toggled.connect(func(on: bool) -> void:
		only_missing = on
		show_kind(current_kind))
	row.add_child(_missing_button)
	var hint := Label.new()
	hint.text = "[Q/E] Pestaña   [P] Plano"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override(&"font_size", 20)
	hint.add_theme_color_override(&"font_color", _palette.text_dim)
	row.add_child(hint)
	var back: Button = _flat_button("Volver (Esc)", _palette.primary)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(close)
	row.add_child(back)
	return row


## Entries of a kind in blocks: { "title", "color", "entries", "seen", "total" }.
func _grouped(kind: StringName) -> Array[Dictionary]:
	var groups: Dictionary = {}
	var order: Array = []
	for entry: Dictionary in CodexCatalog.get_entries(kind):
		var key: Array = _group_of(entry)  # [sort key, title]
		if not groups.has(key[1]):
			groups[key[1]] = {"title": key[1], "color": CodexCatalog.color_of(entry), "entries": [], "seen": 0, "total": 0}
			order.append(key)
		var group: Dictionary = groups[key[1]]
		var seen: bool = CodexCatalog.is_seen(_profile, kind, entry["id"])
		group["total"] += 1
		group["seen"] += 1 if seen else 0
		if not (only_missing and seen):
			group["entries"].append(entry)
	order.sort_custom(func(a: Array, b: Array) -> bool:
		return a[0] < b[0] if a[0] != b[0] else String(a[1]) < String(b[1]))
	var list: Array[Dictionary] = []
	for key: Array in order:
		if not groups[key[1]]["entries"].is_empty():
			list.append(groups[key[1]])
	return list


func _group_of(entry: Dictionary) -> Array:
	match entry["kind"]:
		CodexCatalog.ENEMY:
			var enemy_theme: EnemyTheme = ThemeCatalog.get_theme((entry["resource"] as EnemyData).theme)
			return [enemy_theme.stage, enemy_theme.display_name] if enemy_theme != null else [0, "Sin bandera"]
		CodexCatalog.ITEM:
			var rarity: int = (entry["resource"] as ItemData).rarity
			return [rarity, ItemData.name_of_rarity(rarity)]
		CodexCatalog.CARD:
			var type: int = (entry["resource"] as CardData).card_type
			return [type, CardView.TYPE_NAMES[type].capitalize()]
	return [0, TAB_NAMES[entry["kind"]]]


func _add_group(group: Dictionary) -> void:
	var count: int = (group["entries"] as Array).size()
	var width: float = maxf(_scroll.size.x, 900.0) - 14.0
	var few: bool = CodexCatalog.get_entries(current_kind).size() <= BIG_TILES_UP_TO
	var side: float = CodexTile.BIG_SIDE if few else CodexTile.SIDE
	var columns: int = clampi(count, 1, floori((width + GAP) / (side + GAP)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 5)
	_groups.add_child(box)
	var title := Label.new()
	title.text = "%s  %d/%d" % [group["title"], group["seen"], group["total"]]
	title.add_theme_font_size_override(&"font_size", 20)
	title.add_theme_color_override(&"font_color", group["color"])
	box.add_child(title)
	var line := ColorRect.new()
	line.color = Color(group["color"], 0.5)
	line.custom_minimum_size.y = 2.0
	box.add_child(line)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override(&"h_separation", GAP)
	grid.add_theme_constant_override(&"v_separation", GAP)
	box.add_child(grid)
	for entry: Dictionary in group["entries"]:
		var tile := CodexTile.new()
		tile.custom_minimum_size = Vector2(side, side)
		tile.set_entry(entry, _profile)
		tile.focus_entered.connect(_select.bind(tile))
		tile.pressed.connect(tile.grab_focus)
		tile.mouse_entered.connect(tile.grab_focus)
		grid.add_child(tile)
		_tiles.append(tile)


func _select(tile: CodexTile, with_sound: bool = true) -> void:
	if tile.is_queued_for_deletion():
		return
	var changed: bool = _current != tile.entry
	_current = tile.entry
	for other: CodexTile in _tiles:
		if other.selected != (other == tile):
			other.selected = other == tile
	_dossier.show_entry(tile.entry, tile.seen)
	_page.title = "FICHA · %s" % String(_group_of(tile.entry)[1]).to_upper()
	_page.edge = CodexCatalog.color_of(tile.entry)
	_page.queue_redraw()
	_plan_button.visible = CodexPlan.has_plan(tile.entry["kind"])
	var discovered: bool = tile.is_new
	if discovered:
		tile.is_new = false
		CodexCatalog.mark_viewed(_profile, tile.entry["kind"], tile.entry["id"])
	if with_sound and (changed or discovered):
		Sfx.play(&"codex_find" if discovered else &"codex_move")


## Back from the plans: the terminal follows to the last one looked at.
func _on_plan_closed(entry: Dictionary) -> void:
	for tile: CodexTile in _tiles:
		if tile.entry == entry:
			tile.grab_focus()
			_select(tile, false)
			return


func _refresh_tabs() -> void:
	var seen: int = 0
	var total: int = 0
	for kind: StringName in CodexCatalog.KINDS:
		var progress: Vector2i = CodexCatalog.progress(_profile, kind)
		(_tabs[kind] as Button).text = "%s %d/%d" % [TAB_NAMES[kind], progress.x, progress.y]
		if kind == CodexCatalog.SHIP:
			(_tabs[kind] as Button).text = TAB_NAMES[kind]  # ships are always known
			continue
		seen += progress.x
		total += progress.y
	_progress.text = "Descubierto %d de %d" % [seen, total]
	_seen_ratio = float(seen) / float(maxi(1, total))
	_progress_bar.queue_redraw()


func _flat_button(text: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150.0, 42.0)
	button.add_theme_font_size_override(&"font_size", 22)
	button.add_theme_stylebox_override(&"normal", NeonUi.panel_style(color, 0.3, 0))
	button.add_theme_stylebox_override(&"hover", NeonUi.panel_style(color, 0.7, 0))
	button.add_theme_stylebox_override(&"pressed", NeonUi.panel_style(_palette.secondary, 1.0, 0))
	button.add_theme_stylebox_override(&"hover_pressed", NeonUi.panel_style(_palette.secondary, 1.0, 0))
	return button
