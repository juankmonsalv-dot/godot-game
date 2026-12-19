class_name TalentTreeScreen
extends Control
## A ship's talent tree over the ship selection: 3 columns (Casco, Arsenal,
## Logística) of 3 nodes, bought in order with the profile's cores. Click a
## node to buy it; "Reiniciar árbol" gives every core back. Esc / Cerrar
## closes it. Built in code; ShipTalents holds the rules.

signal closed()

const BRANCH_NAMES: PackedStringArray = ["CASCO", "ARSENAL", "LOGÍSTICA"]
const BRANCH_COLORS: Array[Color] = [Color(0.45, 1.0, 0.6), Color(1.0, 0.55, 0.4), Color(0.45, 0.8, 1.0)]
const NODE_SIZE: Vector2 = Vector2(300.0, 118.0)
const OWNED_COLOR: Color = Color(0.5, 1.0, 0.6)
const LOCKED_COLOR: Color = Color(1.0, 1.0, 1.0, 0.35)

var ship: ShipData
var profile: Node

var _node_buttons: Dictionary = {}  # TalentNode -> Button
var _cores_label: Label
var _reset_button: Button


## `profile` defaults to the Profile autoload.
func open(for_ship: ShipData, with_profile: Node = null) -> void:
	ship = for_ship
	profile = with_profile if with_profile != null else get_node_or_null(^"/root/Profile")
	_build()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


## Buys `node` if the rules allow it (tests and clicks).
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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.03, 0.88)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(ship.color))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 14)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 24)
	layout.add_child(header)
	var title: Label = _label(header, "%s · ÁRBOL DE TALENTOS" % ship.display_name.to_upper(), 28, ship.color)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cores_label = _label(header, "", 22, Color(1.0, 0.85, 0.35))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 18)
	layout.add_child(columns)
	for branch: int in 3:
		var column := VBoxContainer.new()
		column.add_theme_constant_override(&"separation", 10)
		columns.add_child(column)
		var head: Label = _label(column, BRANCH_NAMES[branch], 20, BRANCH_COLORS[branch])
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for tier: int in range(1, 4):
			var node: TalentNode = ShipTalents.get_tier_node(ship, branch, tier)
			if node != null:
				column.add_child(_node_button(node, BRANCH_COLORS[branch]))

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


func _node_button(node: TalentNode, color: Color) -> Button:
	var button := Button.new()
	button.name = String(node.id)
	button.custom_minimum_size = NODE_SIZE
	button.pressed.connect(func() -> void: buy(node))
	var box := VBoxContainer.new()
	box.name = "Box"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 2)
	button.add_child(box)
	_label(box, node.display_name, 18, color).name = "Name"
	_label(box, node.description, 13, Color(1, 1, 1, 0.8)).name = "Description"
	_label(box, "", 14, Color.WHITE).name = "State"
	_node_buttons[node] = button
	return button


func _refresh() -> void:
	var cores: int = profile.get_cores() if profile != null else 0
	_cores_label.text = "Núcleos: %d" % cores
	_reset_button.disabled = ShipTalents.get_spent(profile, ship) == 0
	for node: TalentNode in _node_buttons:
		var button: Button = _node_buttons[node]
		var state: Label = button.get_node(^"Box/State") as Label
		var owned: bool = ShipTalents.is_owned(profile, ship, node)
		var reachable: bool = ShipTalents.is_reachable(profile, ship, node)
		button.disabled = not ShipTalents.can_buy(profile, ship, node)
		button.modulate = Color.WHITE if owned or reachable else Color(1, 1, 1, 0.55)
		if owned:
			state.text = "✓ Comprado"
			state.add_theme_color_override(&"font_color", OWNED_COLOR)
		elif not reachable:
			state.text = "Requiere el nodo anterior · %d" % node.cost
			state.add_theme_color_override(&"font_color", LOCKED_COLOR)
		else:
			state.text = "Comprar · %d Núcleos" % node.cost
			state.add_theme_color_override(&"font_color",
					Color(1.0, 0.85, 0.35) if cores >= node.cost else Color(1.0, 0.5, 0.45))


func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = NODE_SIZE.x - 20.0
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
