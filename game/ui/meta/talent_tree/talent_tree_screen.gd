class_name TalentTreeScreen
extends Control
## A ship's talent tree, WoW style, over the ship selection: an opaque full
## screen (nothing of the selection shows through) with 3 branches (Casco,
## Arsenal, Logística) of 5 rows. A row opens with the cores spent in its
## branch; a click buys the next rank of a node. The ship takes at most
## ShipTalents.CAP cores. "Reiniciar árbol" gives every core back. Esc / Cerrar
## closes it. Built in code; ShipTalents holds the rules.

signal closed()

const BRANCH_NAMES: PackedStringArray = ["CASCO", "ARSENAL", "LOGÍSTICA"]
const BRANCH_COLORS: Array[Color] = [Color(0.45, 1.0, 0.6), Color(1.0, 0.55, 0.4), Color(0.45, 0.8, 1.0)]
const BACKGROUND: Color = Color(0.012, 0.012, 0.03, 1.0)
const SLOT_SIZE: Vector2 = Vector2(116.0, 78.0)
const INFO_WIDTH: float = 1240.0
const GOLD: Color = Color(1.0, 0.85, 0.35)
const LOCKED_COLOR: Color = Color(1.0, 1.0, 1.0, 0.3)
const BAD_COLOR: Color = Color(1.0, 0.5, 0.45)

var ship: ShipData
var profile: Node

var _node_buttons: Dictionary = {}  # TalentNode -> Button
var _row_labels: Dictionary = {}  # Vector2i(branch, tier) -> Label
var _branch_labels: Array[Label] = []
var _cores_label: Label
var _cap_label: Label
var _cap_bar: ProgressBar
var _info_name: Label
var _info_text: Label
var _info_state: Label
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
	closed.emit()
	queue_free()


## Buys the next rank of `node` if the rules allow it (tests and clicks).
func buy(node: TalentNode) -> bool:
	var bought: bool = ShipTalents.buy(profile, ship, node)
	if bought:
		Sfx.play(&"ui_click")
	_refresh()
	return bought


func reset_tree() -> int:
	var refund: int = ShipTalents.reset(profile, ship)
	_refresh()
	return refund


func get_node_button(node: TalentNode) -> Button:
	return _node_buttons.get(node) as Button


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.name = "Background"
	shade.color = BACKGROUND
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 14)
	center.add_child(layout)

	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 28)
	layout.add_child(header)
	var title: Label = _label(header, "%s · ÁRBOL DE TALENTOS" % ship.display_name.to_upper(), 28, ship.color)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cap_box := VBoxContainer.new()
	cap_box.add_theme_constant_override(&"separation", 2)
	header.add_child(cap_box)
	_cap_label = _label(cap_box, "", 18, Color.WHITE)
	_cap_bar = ProgressBar.new()
	_cap_bar.name = "CapBar"
	_cap_bar.max_value = ShipTalents.CAP
	_cap_bar.show_percentage = false
	_cap_bar.custom_minimum_size = Vector2(240.0, 10.0)
	cap_box.add_child(_cap_bar)
	_cores_label = _label(header, "", 22, GOLD)

	var branches := HBoxContainer.new()
	branches.add_theme_constant_override(&"separation", 20)
	layout.add_child(branches)
	for branch: int in 3:
		branches.add_child(_branch_panel(branch))

	var info := PanelContainer.new()
	info.add_theme_stylebox_override(&"panel", NeonUi.panel_style(ship.color, 0.6))
	info.custom_minimum_size.y = 92.0
	layout.add_child(info)
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override(&"separation", 2)
	info.add_child(info_box)
	_info_name = _label(info_box, "", 18, ship.color, INFO_WIDTH)
	_info_text = _label(info_box, "", 15, Color(1, 1, 1, 0.85), INFO_WIDTH)
	_info_state = _label(info_box, "", 14, GOLD, INFO_WIDTH)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override(&"separation", 24)
	layout.add_child(footer)
	_reset_button = Button.new()
	_reset_button.name = "ResetButton"
	_reset_button.text = "Reiniciar árbol"
	_reset_button.pressed.connect(reset_tree)
	footer.add_child(_reset_button)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Cerrar"
	close_button.pressed.connect(close)
	footer.add_child(close_button)
	close_button.grab_focus.call_deferred()


func _branch_panel(branch: int) -> PanelContainer:
	var color: Color = BRANCH_COLORS[branch]
	var panel := PanelContainer.new()
	panel.name = "Branch%d" % branch
	panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(color, 0.7))
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	margin.add_child(column)
	var head: Label = _label(column, "", 20, color)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_branch_labels.append(head)
	for tier: int in range(1, ShipTalents.ROWS + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		column.add_child(row)
		var need: Label = _label(row, str(ShipTalents.row_requirement(tier)) if tier > 1 else "", 13, LOCKED_COLOR)
		need.custom_minimum_size = Vector2(26.0, 0.0)
		need.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		need.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_row_labels[Vector2i(branch, tier)] = need
		var slots: Array[Control] = [null, null, null]
		for node: TalentNode in ShipTalents.get_row(ship, branch, tier):
			slots[clampi(node.column, 0, 2)] = _node_button(node, color)
		for slot: Control in slots:
			if slot == null:
				slot = Control.new()
				slot.custom_minimum_size = SLOT_SIZE
				slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(slot)
	return panel


func _node_button(node: TalentNode, color: Color) -> Button:
	var button := Button.new()
	button.name = String(node.id)
	button.custom_minimum_size = SLOT_SIZE
	button.pressed.connect(func() -> void: buy(node))
	button.mouse_entered.connect(_show_info.bind(node))
	button.focus_entered.connect(_show_info.bind(node))
	var box := VBoxContainer.new()
	box.name = "Box"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 0)
	button.add_child(box)
	var title: Label = _label(box, node.display_name, 14, color, SLOT_SIZE.x - 12.0)
	title.name = "Name"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rank: Label = _label(box, "", 16, Color.WHITE)
	rank.name = "Rank"
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.set_meta(&"color", color)
	_node_buttons[node] = button
	return button


func _refresh() -> void:
	var cores: int = profile.get_cores() if profile != null else 0
	var spent: int = ShipTalents.get_spent(profile, ship)
	_cores_label.text = "Núcleos: %d" % cores
	_cap_label.text = "Invertidos %d / %d" % [spent, ShipTalents.CAP]
	_cap_bar.value = spent
	_reset_button.disabled = spent == 0
	for branch: int in 3:
		var in_branch: int = ShipTalents.get_spent(profile, ship, branch)
		_branch_labels[branch].text = "%s  ·  %d" % [BRANCH_NAMES[branch], in_branch]
		for tier: int in range(2, ShipTalents.ROWS + 1):
			var need: Label = _row_labels[Vector2i(branch, tier)]
			var open_row: bool = in_branch >= ShipTalents.row_requirement(tier)
			need.add_theme_color_override(&"font_color", BRANCH_COLORS[branch] if open_row else LOCKED_COLOR)
	for node: TalentNode in _node_buttons:
		_refresh_button(node)
	if _shown != null:
		_show_info(_shown)
	else:
		_info_name.text = "Pasa el ratón por un talento"
		_info_text.text = "Las filas se abren con los Núcleos invertidos en su rama. Máximo %d por nave: ve a fondo en una rama y un poco en las otras." % ShipTalents.CAP
		_info_state.text = ""


func _refresh_button(node: TalentNode) -> void:
	var button: Button = _node_buttons[node]
	var color: Color = button.get_meta(&"color")
	var rank: int = ShipTalents.get_rank(profile, ship, node)
	var reachable: bool = ShipTalents.is_reachable(profile, ship, node)
	button.disabled = not ShipTalents.can_buy(profile, ship, node)
	(button.get_node(^"Box/Rank") as Label).text = "%d/%d" % [rank, node.max_rank]
	var edge: Color = color
	var fill: Color = Color(0.03, 0.03, 0.06)
	if rank >= node.max_rank:
		edge = GOLD
		fill = Color(color, 0.22)
	elif rank > 0:
		fill = Color(color, 0.12)
	elif not reachable:
		edge = Color(0.5, 0.5, 0.55, 0.35)
	var usable: bool = rank > 0 or (reachable and ShipTalents.fits_cap(profile, ship, node))
	button.modulate = Color.WHITE if usable else Color(1, 1, 1, 0.45)
	var style: StyleBoxFlat = NeonUi.panel_style(edge)
	style.bg_color = fill
	var hover: StyleBoxFlat = style.duplicate()
	hover.bg_color = Color(color, 0.3)
	for state: StringName in [&"normal", &"disabled", &"pressed"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override(&"hover", hover)
	button.add_theme_stylebox_override(&"focus", hover)


func _show_info(node: TalentNode) -> void:
	_shown = node
	var rank: int = ShipTalents.get_rank(profile, ship, node)
	_info_name.text = "%s   ·   Rango %d/%d" % [node.display_name, rank, node.max_rank]
	_info_name.add_theme_color_override(&"font_color", BRANCH_COLORS[node.branch])
	_info_text.text = node.description
	var color: Color = GOLD
	if rank >= node.max_rank:
		_info_state.text = "✓ Completo"
	elif not ShipTalents.is_reachable(profile, ship, node):
		_info_state.text = "Requiere %d Núcleos invertidos en %s" % [ShipTalents.row_requirement(node.tier),
				BRANCH_NAMES[node.branch].capitalize()]
		color = LOCKED_COLOR
	elif not ShipTalents.fits_cap(profile, ship, node):
		_info_state.text = "Tope de %d Núcleos alcanzado: reinicia para repartir de otra forma" % ShipTalents.CAP
		color = BAD_COLOR
	else:
		var cores: int = profile.get_cores() if profile != null else 0
		_info_state.text = "Clic: siguiente rango · %d Núcleos" % node.cost
		if cores < node.cost:
			_info_state.text += " (te faltan %d)" % (node.cost - cores)
			color = BAD_COLOR
	_info_state.add_theme_color_override(&"font_color", color)


## `wrap_width` > 0 wraps the text at that width.
func _label(parent: Control, text: String, size: int, color: Color, wrap_width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = text
	if wrap_width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wrap_width
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
