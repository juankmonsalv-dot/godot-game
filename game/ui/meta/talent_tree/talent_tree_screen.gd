class_name TalentTreeScreen
extends Control
## A ship's talent tree over the ship selection: an opaque full screen with 3
## branches (Casco, Arsenal, Logística) of 5 rows. A row opens with the cores
## spent in its branch; a click buys the next rank and a right click gives one
## back. The last row has two capstones and only one can be owned. The detail
## panel shows the talent, the ship panel what the build (or the talent under
## the mouse) changes. "Reiniciar árbol" gives every core back. Esc / Cerrar
## closes it. Built in code; ShipTalents holds the rules, TalentTreeLayout the
## positions, TalentTreeLinks the art behind.

signal closed()

const BRANCH_NAMES: PackedStringArray = ["CASCO", "ARSENAL", "LOGÍSTICA"]
const BRANCH_COLORS: Array[Color] = [Color(0.45, 1.0, 0.6), Color(1.0, 0.55, 0.4), Color(0.45, 0.8, 1.0)]
const BACKGROUND: Color = Color(0.012, 0.012, 0.03, 1.0)
const GOLD: Color = Color(1.0, 0.85, 0.35)
const LOCKED_COLOR: Color = Color(0.7, 0.72, 0.8)
const BAD_COLOR: Color = Color(1.0, 0.5, 0.45)
const GOOD_COLOR: Color = Color(0.5, 1.0, 0.6)
const STAT_NAMES: PackedStringArray = ["Casco", "Velocidad", "Daño", "Cadencia", "Invulnerable", "Habilidad", "Energía", "Dinero"]

## How the tree looks. Set it before open().
var look: TalentTreeLayout.Look = TalentTreeLayout.Look.PANELS
var ship: ShipData
var profile: Node

var _node_buttons: Dictionary = {}  # TalentNode -> TalentNodeButton
var _board: Control
var _cores_label: Label
var _cap_label: Label
var _cap_bar: ProgressBar
var _info_icon: TextureRect
var _info_name: Label
var _info_text: Label
var _info_state: Label
var _stat_labels: Array[Label] = []
var _reset_button: Button
var _shown: TalentNode


## `profile` defaults to the Profile autoload.
func open(for_ship: ShipData, with_profile: Node = null) -> void:
	ship = for_ship
	profile = with_profile if with_profile != null else get_node_or_null(^"/root/Profile")
	ShipTalents.refund_legacy(profile)
	_build()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	Sfx.play(&"ui_back")
	closed.emit()
	queue_free()


## Buys the next rank of `node` if the rules allow it (tests and clicks).
func buy(node: TalentNode) -> bool:
	var spent: int = ShipTalents.get_spent(profile, ship, node.branch)
	var bought: bool = ShipTalents.buy(profile, ship, node)
	if bought:
		var now: int = ShipTalents.get_spent(profile, ship, node.branch)
		var opened: int = 0
		for tier: int in range(2, ShipTalents.ROWS + 1):
			var need: int = ShipTalents.row_requirement(tier)
			if spent < need and now >= need:
				opened = tier
		if node.tier == ShipTalents.ROWS:
			Sfx.play(&"talent_capstone")
		elif ShipTalents.is_maxed(profile, ship, node):
			Sfx.play(&"talent_full")
		else:
			# Every rank sounds a little higher.
			Sfx.play(&"talent_rank", 0.0, 1.0 + 0.12 * (ShipTalents.get_rank(profile, ship, node) - 1))
		get_node_button(node).burst()
		if opened > 0:
			Sfx.play(&"talent_row")
			for other: TalentNode in ShipTalents.get_row(ship, node.branch, opened):
				get_node_button(other).burst()
	_refresh()
	return bought


## Gives the last rank of `node` back.
func refund(node: TalentNode) -> bool:
	var refunded: bool = ShipTalents.refund_rank(profile, ship, node)
	if refunded:
		Sfx.play(&"talent_refund")
	else:
		_deny(node)
	_refresh()
	return refunded


func reset_tree() -> int:
	var total: int = ShipTalents.reset(profile, ship)
	if total > 0:
		Sfx.play(&"talent_reset")
	_refresh()
	return total


func get_node_button(node: TalentNode) -> TalentNodeButton:
	return _node_buttons.get(node) as TalentNodeButton


## Shows `node` in the detail panel, as if the mouse was over it.
func show_node(node: TalentNode) -> void:
	_show_info(node)


func _deny(node: TalentNode) -> void:
	Sfx.play(&"talent_denied")
	get_node_button(node).deny()


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.name = "Background"
	shade.color = BACKGROUND
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_board = Control.new()
	_board.name = "Board"
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_board.offset_left = -TalentTreeLayout.BOARD.x * 0.5
	_board.offset_top = -TalentTreeLayout.BOARD.y * 0.5
	_board.offset_right = TalentTreeLayout.BOARD.x * 0.5
	_board.offset_bottom = TalentTreeLayout.BOARD.y * 0.5
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	var links := TalentTreeLinks.new()
	links.name = "Links"
	links.setup(self)
	links.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.add_child(links)
	for node: TalentNode in ship.talents:
		if node != null:
			_add_node(node)
	_build_header()
	match look:
		TalentTreeLayout.Look.STAR_MAP:
			_add_ship(TalentTreeLayout.CENTER, 34.0)
			_build_info(Rect2(1276.0, 530.0, 304.0, 290.0), true)
			_build_stats(Rect2(20.0, 560.0, 262.0, 270.0), 1)
			_build_footer(Vector2(1276.0, 838.0))
		TalentTreeLayout.Look.CIRCUIT:
			_add_ship(Vector2(155.0, 300.0), 58.0)
			_build_info(Rect2(1216.0, 104.0, 360.0, 420.0), true)
			_build_stats(Rect2(20.0, 470.0, 262.0, 270.0), 1)
			_build_footer(Vector2(1216.0, 560.0))
		_:
			_build_info(Rect2(40.0, 703.0, 860.0, 136.0), false)
			_build_stats(Rect2(916.0, 703.0, 644.0, 136.0), 2)
			_build_footer(Vector2(652.0, 852.0))


func _add_node(node: TalentNode) -> void:
	var button := TalentNodeButton.new()
	var side: float = TalentTreeLayout.node_side(look, node.tier)
	button.setup(node, BRANCH_COLORS[node.branch], TalentTreeLayout.node_frame(look, node.tier), side)
	button.position = TalentTreeLayout.node_center(look, node.branch, node.tier, node.column) - button.size * 0.5
	button.pressed.connect(func() -> void: buy(node))
	button.gui_input.connect(_on_node_input.bind(node))
	button.mouse_entered.connect(_on_node_hovered.bind(node))
	button.focus_entered.connect(_show_info.bind(node))
	_board.add_child(button)
	_node_buttons[node] = button


func _on_node_hovered(node: TalentNode) -> void:
	Sfx.play(&"ui_hover")
	_show_info(node)


func _on_node_input(event: InputEvent, node: TalentNode) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		refund(node)
	elif click.button_index == MOUSE_BUTTON_LEFT and get_node_button(node).disabled:
		_deny(node)


func _add_ship(center: Vector2, radius: float) -> void:
	var body := ShipBody.new()
	body.design = ship.design
	body.color = ship.color
	body.radius = radius
	body.rotation = -PI * 0.5
	body.position = center
	_board.add_child(body)


func _build_header() -> void:
	var title: Label = _label(_board, "%s · ÁRBOL DE TALENTOS" % ship.display_name.to_upper(), 42, ship.color)
	title.position = Vector2(40.0, 24.0)
	var core := TextureRect.new()
	core.texture = load("res://assets/textures/talents/logistics_core.png") as Texture2D
	core.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	core.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	core.size = Vector2(44.0, 44.0)
	core.position = Vector2(1340.0, 28.0)
	_board.add_child(core)
	_cores_label = _label(_board, "", 32, GOLD)
	_cores_label.position = Vector2(1394.0, 30.0)
	_cap_label = _label(_board, "", 24, Color.WHITE)
	_cap_label.position = Vector2(960.0, 20.0)
	_cap_bar = ProgressBar.new()
	_cap_bar.name = "CapBar"
	_cap_bar.max_value = ShipTalents.CAP
	_cap_bar.show_percentage = false
	_cap_bar.position = Vector2(960.0, 54.0)
	_cap_bar.size = Vector2(340.0, 16.0)
	_cap_bar.add_theme_stylebox_override(&"background", NeonUi.panel_style(GOLD, 0.5, 0))
	_cap_bar.add_theme_stylebox_override(&"fill", NeonUi.bar_fill(GOLD))
	_board.add_child(_cap_bar)


func _panel(rect: Rect2, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var style: StyleBoxFlat = NeonUi.panel_style(color, 0.7, 0)
	style.bg_color = Color(0.02, 0.022, 0.05, 0.94)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override(&"panel", style)
	panel.position = rect.position
	panel.custom_minimum_size = rect.size
	panel.size = rect.size
	_board.add_child(panel)
	return panel


## Detail of a talent: `tall` = icon above the text, else beside it.
func _build_info(rect: Rect2, tall: bool) -> void:
	var panel: PanelContainer = _panel(rect, ship.color)
	panel.name = "Info"
	var line: BoxContainer = VBoxContainer.new() if tall else HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 14)
	panel.add_child(line)
	_info_icon = TextureRect.new()
	_info_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_info_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var side: float = 128.0 if rect.size.y > 300.0 else (72.0 if tall else 96.0)
	_info_icon.custom_minimum_size = Vector2(side, side)
	line.add_child(_info_icon)
	var text := VBoxContainer.new()
	text.add_theme_constant_override(&"separation", 2)
	line.add_child(text)
	var width: float = rect.size.x - 24.0 - (0.0 if tall else side + 14.0)
	_info_name = _label(text, "", 28, ship.color, width)
	_info_text = _label(text, "", 22, Color(1, 1, 1, 0.92), width)
	_info_state = _label(text, "", 20, GOLD, width)


## What the build changes, stat by stat, in `columns` columns.
func _build_stats(rect: Rect2, columns: int) -> void:
	var panel: PanelContainer = _panel(rect, ship.color)
	panel.name = "Stats"
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override(&"v_separation", -1)
	grid.add_theme_constant_override(&"h_separation", 24)
	panel.add_child(grid)
	for stat: String in STAT_NAMES:
		var label: Label = _label(grid, "", 20, Color.WHITE)
		label.custom_minimum_size.x = (rect.size.x - 24.0 * columns) / columns
		_stat_labels.append(label)


func _build_footer(at: Vector2) -> void:
	var footer := HBoxContainer.new()
	footer.position = at
	footer.add_theme_constant_override(&"separation", 16)
	_board.add_child(footer)
	_reset_button = _footer_button(footer, "ResetButton", "Reiniciar árbol", BAD_COLOR)
	_reset_button.pressed.connect(reset_tree)
	var close_button: Button = _footer_button(footer, "CloseButton", "Cerrar", ship.color)
	close_button.pressed.connect(close)
	close_button.grab_focus.call_deferred()


func _footer_button(parent: Control, id: String, text: String, color: Color) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.add_theme_font_override(&"font", NeonUi.PIXEL_FONT)
	button.add_theme_font_size_override(&"font_size", 24)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var lit: bool = state == &"hover" or state == &"focus"
		var style: StyleBoxFlat = NeonUi.panel_style(color, 0.3 if state == &"disabled" else (1.0 if lit else 0.7), 0)
		style.content_margin_left = 16.0
		style.content_margin_right = 16.0
		if lit:
			style.bg_color = Color(color, 0.25)
		button.add_theme_stylebox_override(state, style)
	parent.add_child(button)
	return button


func _refresh() -> void:
	var cores: int = profile.get_cores() if profile != null else 0
	var spent: int = ShipTalents.get_spent(profile, ship)
	_cores_label.text = "%d Núcleos" % cores
	_cap_label.text = "Invertidos %d / %d" % [spent, ShipTalents.CAP]
	_cap_bar.value = spent
	_reset_button.disabled = spent == 0
	for node: TalentNode in _node_buttons:
		var button: TalentNodeButton = _node_buttons[node]
		var reachable: bool = ShipTalents.is_reachable(profile, ship, node)
		button.disabled = not ShipTalents.can_buy(profile, ship, node)
		button.show_state(ShipTalents.get_rank(profile, ship, node), reachable,
				ShipTalents.get_owned_rival(profile, ship, node) != null)
	if _shown != null:
		_show_info(_shown)
	else:
		_info_icon.texture = load("res://assets/textures/talents/logistics_core.png") as Texture2D
		_info_name.text = "Elige un talento"
		_info_text.text = "Cada fila se abre con los Núcleos invertidos en su rama. Máximo %d por nave." % ShipTalents.CAP
		_info_state.text = "Clic: comprar rango · Clic derecho: devolverlo"
		_refresh_stats(null)


func _show_info(node: TalentNode) -> void:
	_shown = node
	var rank: int = ShipTalents.get_rank(profile, ship, node)
	_info_icon.texture = TalentNodeButton.icon_of(node)
	_info_name.text = "%s  %d/%d" % [node.display_name, rank, node.max_rank]
	_info_name.add_theme_color_override(&"font_color", BRANCH_COLORS[node.branch])
	_info_text.text = node.description
	var color: Color = GOLD
	var rival: TalentNode = ShipTalents.get_owned_rival(profile, ship, node)
	if rank >= node.max_rank:
		_info_state.text = "Completo · Clic derecho: devolver"
	elif not ShipTalents.is_reachable(profile, ship, node):
		_info_state.text = "Requiere %d Núcleos invertidos en %s" % [ShipTalents.row_requirement(node.tier),
				BRANCH_NAMES[node.branch].capitalize()]
		color = LOCKED_COLOR
	elif not ShipTalents.fits_cap(profile, ship, node):
		_info_state.text = "Tope de %d Núcleos: devuelve algún rango para cambiar" % ShipTalents.CAP
		color = BAD_COLOR
	elif rival != null:
		_info_state.text = "Clic: cambiar por %s (sin costo)" % rival.display_name
	else:
		var cores: int = profile.get_cores() if profile != null else 0
		_info_state.text = "Clic: siguiente rango · %d Núcleos" % node.cost
		if cores < node.cost:
			_info_state.text += " (te faltan %d)" % (node.cost - cores)
			color = BAD_COLOR
	_info_state.add_theme_color_override(&"font_color", color)
	_refresh_stats(node if rank < node.max_rank else null)


## Numbers behind STAT_NAMES for a build.
func _stats_of(nodes: Array[TalentNode]) -> PackedFloat32Array:
	var result: ShipData = ShipTalents.apply_to_ship(ship, nodes)
	return PackedFloat32Array([result.max_hp, result.move_speed, result.damage, result.attack_speed,
			result.invulnerability_time, result.ability.cooldown if result.ability != null else 0.0,
			result.energy_regen_multiplier * 100.0, ShipTalents.get_start_money(nodes)])


func _stat_text(stat: int, value: float) -> String:
	match stat:
		0, 1: return "%d" % roundi(value)
		2, 3: return "%.1f" % value
		4, 5: return "%.1f s" % value
		6: return "%d %%" % roundi(value)
		_: return "%d $" % roundi(value)


## Ship → build, or build → build with one more rank of `preview`.
func _refresh_stats(preview: TalentNode) -> void:
	var owned: Array[TalentNode] = ShipTalents.get_owned(profile, ship)
	var before: PackedFloat32Array = _stats_of([] as Array[TalentNode])
	var now: PackedFloat32Array = _stats_of(owned)
	var next: PackedFloat32Array = now
	if preview != null:
		var with_node: Array[TalentNode] = owned.duplicate()
		var rival: TalentNode = ShipTalents.get_owned_rival(profile, ship, preview)
		with_node = with_node.filter(func(node: TalentNode) -> bool: return node != rival)
		with_node.append(preview)
		next = _stats_of(with_node)
	for stat: int in STAT_NAMES.size():
		var label: Label = _stat_labels[stat]
		var changes: bool = not is_equal_approx(next[stat], now[stat])
		var from: float = now[stat] if changes else before[stat]
		var to: float = next[stat] if changes else now[stat]
		var color: Color = Color(1, 1, 1, 0.75)
		if is_equal_approx(from, to):
			label.text = "%s: %s" % [STAT_NAMES[stat], _stat_text(stat, to)]
		else:
			label.text = "%s: %s → %s" % [STAT_NAMES[stat], _stat_text(stat, from), _stat_text(stat, to)]
			# A shorter ability cooldown is the good direction.
			var better: bool = (to < from) if stat == 5 else (to > from)
			color = (GOLD if changes else GOOD_COLOR) if better else BAD_COLOR
		label.add_theme_color_override(&"font_color", color)


## `wrap_width` > 0 wraps the text at that width.
func _label(parent: Control, text: String, font_size: int, color: Color, wrap_width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	if wrap_width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wrap_width
	label.add_theme_font_override(&"font", NeonUi.PIXEL_FONT)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.02))
	label.add_theme_constant_override(&"outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
