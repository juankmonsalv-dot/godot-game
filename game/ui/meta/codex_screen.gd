class_name CodexScreen
extends Control
## The codex, opened from its beacon on the main menu: tabs for enemies,
## bosses, items and ships, a grid of tiles and a detail panel. Entries the
## profile has not seen yet are dark silhouettes named "???" (Juan, 2026-12-18).
## The ships tab holds each ship's records. Esc or "Volver" emits `closed`.
## Built in code; reads the Profile autoload by path.

signal closed()

const TILE: float = 84.0
const TAB_NAMES: Dictionary = {
	CodexCatalog.ENEMY: "Enemigos",
	CodexCatalog.BOSS: "Jefes",
	CodexCatalog.ITEM: "Objetos",
	CodexCatalog.SHIP: "Naves",
}

var current_kind: StringName = CodexCatalog.ENEMY
var _profile: Node
var _palette: NeonPalette
var _tabs: Dictionary = {}
var _grid: GridContainer
var _scroll: ScrollContainer
var _detail_icon: CodexIcon
var _detail_name: Label
var _detail_kind: Label
var _detail_text: Label
var _detail_stats: Label
var _total: Label
var _back: Button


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


func close() -> void:
	hide()
	closed.emit()


## Fills the grid with one kind's entries and selects the first.
func show_kind(kind: StringName) -> void:
	current_kind = kind
	for key: StringName in _tabs:
		(_tabs[key] as Button).button_pressed = key == kind
	for child: Node in _grid.get_children():
		child.queue_free()
	var first: Button = null
	for entry: Dictionary in CodexCatalog.get_entries(kind):
		var tile: Button = _make_tile(entry)
		_grid.add_child(tile)
		if first == null:
			first = tile
	_scroll.scroll_vertical = 0
	if first != null:
		first.grab_focus.call_deferred()


## Tiles of the current tab (tests).
func get_tiles() -> Array[Button]:
	var tiles: Array[Button] = []
	for child: Node in _grid.get_children():
		if child is Button and not child.is_queued_for_deletion():
			tiles.append(child)
	return tiles


func get_detail_name() -> String:
	return _detail_name.text


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(_palette.background, 0.94)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	margin.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title: Label = _label("CODEX", 48, _palette.primary)
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_total = _label("", 24, _palette.text_dim)
	header.add_child(_total)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override(&"separation", 10)
	column.add_child(tab_row)
	for kind: StringName in CodexCatalog.KINDS:
		var tab := Button.new()
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(190.0, 44.0)
		tab.add_theme_font_size_override(&"font_size", 24)
		tab.add_theme_stylebox_override(&"normal", NeonUi.panel_style(_palette.primary, 0.3, 0))
		tab.add_theme_stylebox_override(&"hover", NeonUi.panel_style(_palette.primary, 0.7, 0))
		tab.add_theme_stylebox_override(&"pressed", NeonUi.panel_style(_palette.secondary, 1.0, 0))
		tab.add_theme_stylebox_override(&"focus", NeonUi.panel_style(_palette.secondary, 0.8, 0))
		tab.pressed.connect(show_kind.bind(kind))
		tab_row.add_child(tab)
		_tabs[kind] = tab
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 18)
	column.add_child(body)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 8
	_grid.add_theme_constant_override(&"h_separation", 8)
	_grid.add_theme_constant_override(&"v_separation", 8)
	_scroll.add_child(_grid)
	_scroll.resized.connect(func() -> void:
		_grid.columns = maxi(1, floori((_scroll.size.x - 12.0) / (TILE + 8.0))))
	body.add_child(_build_detail())
	_back = Button.new()
	_back.text = "Volver (Esc)"
	_back.custom_minimum_size = Vector2(220.0, 44.0)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_END
	_back.add_theme_font_size_override(&"font_size", 24)
	_back.pressed.connect(close)
	column.add_child(_back)


func _build_detail() -> Control:
	var panel := PanelContainer.new()
	var style: StyleBoxFlat = NeonUi.panel_style(_palette.primary, 0.6, 0)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override(&"panel", style)
	panel.custom_minimum_size = Vector2(380.0, 0.0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	panel.add_child(box)
	_detail_icon = CodexIcon.new()
	_detail_icon.custom_minimum_size = Vector2(0.0, 170.0)
	box.add_child(_detail_icon)
	_detail_name = _label("", 36, _palette.text)
	box.add_child(_detail_name)
	_detail_kind = _label("", 20, _palette.text_dim)
	box.add_child(_detail_kind)
	_detail_text = _label("", 20, _palette.text)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size = Vector2(340.0, 0.0)
	box.add_child(_detail_text)
	_detail_stats = _label("", 22, _palette.accent)
	_detail_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_stats.custom_minimum_size = Vector2(340.0, 0.0)
	box.add_child(_detail_stats)
	return panel


func _make_tile(entry: Dictionary) -> Button:
	var seen: bool = CodexCatalog.is_seen(_profile, entry["kind"], entry["id"])
	var color: Color = _entry_color(entry) if seen else _palette.text_dim
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(TILE, TILE)
	tile.add_theme_stylebox_override(&"normal", NeonUi.panel_style(color, 0.3 if seen else 0.15, 0))
	tile.add_theme_stylebox_override(&"hover", NeonUi.panel_style(color, 0.8, 0))
	tile.add_theme_stylebox_override(&"pressed", NeonUi.panel_style(color, 1.0, 0))
	tile.add_theme_stylebox_override(&"focus", NeonUi.panel_style(_palette.secondary, 1.0, 0))
	tile.tooltip_text = entry["name"] if seen else "???"
	var icon := CodexIcon.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.entry = entry
	icon.seen = seen
	tile.add_child(icon)
	if not seen:
		var mark: Label = _label("?", 26, Color(_palette.text_dim, 0.8))
		mark.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		mark.position -= Vector2(16.0, 32.0)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(mark)
	tile.focus_entered.connect(_show_detail.bind(entry, seen))
	tile.mouse_entered.connect(tile.grab_focus)
	return tile


func _show_detail(entry: Dictionary, seen: bool) -> void:
	_detail_icon.entry = entry
	_detail_icon.seen = seen
	_detail_name.text = entry["name"] if seen else "???"
	_detail_name.add_theme_color_override(&"font_color", _entry_color(entry) if seen else _palette.text_dim)
	if not seen:
		_detail_kind.text = TAB_NAMES[entry["kind"]]
		_detail_text.text = "Aún no lo has visto. Sigue volando."
		_detail_stats.text = ""
		return
	var resource: Resource = entry["resource"]
	var id: StringName = entry["id"]
	match entry["kind"]:
		CodexCatalog.ENEMY:
			var enemy: EnemyData = resource as EnemyData
			_detail_kind.text = "Enemigo · Vida %d" % enemy.max_health
			_detail_text.text = ""
			_detail_stats.text = "Vencidos: %d" % _stat(ProfileStats.enemy_kills(id))
		CodexCatalog.BOSS:
			var boss: BossData = resource as BossData
			_detail_kind.text = "Jefe · Vida %d" % boss.max_health
			_detail_text.text = ""
			_detail_stats.text = "Vencido %d %s" % [_stat(ProfileStats.boss(id)),
					"vez" if _stat(ProfileStats.boss(id)) == 1 else "veces"]
		CodexCatalog.ITEM:
			var item: ItemData = resource as ItemData
			_detail_kind.text = "Objeto · %s%s" % [ItemData.name_of_rarity(item.rarity), " · Maldito" if item.is_cursed() else ""]
			_detail_text.text = item.description
			_detail_stats.text = "Tomado %d %s" % [_stat(ProfileStats.item_taken(id)),
					"vez" if _stat(ProfileStats.item_taken(id)) == 1 else "veces"]
		CodexCatalog.SHIP:
			var ship: ShipData = resource as ShipData
			_detail_kind.text = "Nave · %s" % ship.weapon_name if ship.weapon_name != "" else "Nave"
			_detail_text.text = ship.description
			_detail_stats.text = "Partidas: %d\nMejor piso: %d\nMás bajas en una partida: %d\nMás daño en una partida: %d" % [
				_stat(ProfileStats.ship_runs(id)),
				_stat(ProfileStats.ship_best(id, RunSummary.FLOOR)),
				_stat(ProfileStats.ship_best(id, RunSummary.KILLS)),
				_stat(ProfileStats.ship_best(id, RunSummary.DAMAGE)),
			]


func _refresh_tabs() -> void:
	var seen: int = 0
	var total: int = 0
	for kind: StringName in CodexCatalog.KINDS:
		var progress: Vector2i = CodexCatalog.progress(_profile, kind)
		var tab: Button = _tabs[kind]
		tab.text = TAB_NAMES[kind] if kind == CodexCatalog.SHIP else "%s %d/%d" % [TAB_NAMES[kind], progress.x, progress.y]
		if kind != CodexCatalog.SHIP:
			seen += progress.x
			total += progress.y
	_total.text = "Descubierto %d / %d" % [seen, total]


func _entry_color(entry: Dictionary) -> Color:
	var resource: Resource = entry["resource"]
	if resource is ItemData:
		return (resource as ItemData).get_rarity_color()
	var color: Variant = resource.get(&"color")
	return color if color is Color else _palette.primary


func _stat(id: StringName) -> int:
	return int(_profile.get_stat(id)) if _profile != null else 0


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
