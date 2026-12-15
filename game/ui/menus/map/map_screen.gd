class_name MapScreen
extends CanvasLayer
## Full-screen route map between floors: the stage's MapView in the middle, a
## header with the stage, money and hull, a legend, and a panel describing the
## node under the mouse (or chosen with the arrows). Click a pulsing node or
## press Enter to fly there. Runs while the game is paused. Knows nothing of
## the rules: RunMap opens it and waits for node_chosen.

signal node_chosen(node: MapNode)

const LEGEND_TYPES: Array[MapNode.Type] = [MapNode.Type.COMBAT, MapNode.Type.ELITE,
		MapNode.Type.EVENT, MapNode.Type.DECISION, MapNode.Type.SHOP, MapNode.Type.WORKSHOP, MapNode.Type.TREASURE,
		MapNode.Type.BOSS]

## Hull shown in the header (optional; set by the run).
@export var player: Player

var is_open: bool = false

var _view: MapView
var _title: Label
var _status: Label
var _info_name: Label
var _info_text: Label
var _info_panel: PanelContainer


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


## Shows `map` with `available` as the nodes the player can pick.
func open(map: RunMapData, available: Array[MapNode]) -> void:
	is_open = true
	_title.text = "Etapa %d · Mapa de ruta" % map.stage
	_status.text = _status_text()
	show()
	_view.interactive = true
	_view.show_map(map, available)
	_view.grab_focus()
	NeonUi.pop_in(_info_panel)


## Shows the map without picking (star map during a run). M or Esc closes it.
func preview(map: RunMapData, available: Array[MapNode]) -> void:
	open(map, available)
	_view.interactive = false
	_view.focused = null
	_info_name.text = "Carta estelar"
	_info_text.text = "Ves toda la etapa. Los nodos que laten son los portales del próximo piso.\nM o Esc para cerrar."


func close() -> void:
	is_open = false
	hide()


## Picks `node` as if clicked. False if it is not reachable now.
func choose(node: MapNode) -> bool:
	return is_open and _view.pick(node)


func get_view() -> MapView:
	return _view


func _on_node_picked(node: MapNode) -> void:
	if not is_open:
		return
	Sfx.play(&"ui_click")
	close()
	node_chosen.emit(node)


func _on_focus_changed(node: MapNode) -> void:
	if node == null:
		_info_name.text = ""
		_info_text.text = "Elige tu próximo destino."
		return
	var color: Color = MapView.TYPE_COLORS.get(node.type, Color.WHITE)
	_info_name.text = "%s · Piso %d" % [node.get_display_name(), node.floor_number]
	_info_name.add_theme_color_override(&"font_color", color)
	var hint: String = ""
	if not _view.available.has(node):
		hint = "\n(No puedes llegar desde aquí)" if not node.visited else "\n(Ya pasaste por aquí)"
	_info_text.text = MapNode.type_description(node.type) + hint
	_info_panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(color, 0.8, 8))


func _status_text() -> String:
	var parts: PackedStringArray = PackedStringArray()
	var state: Node = get_node_or_null(^"/root/GameState")
	if state != null:
		parts.append("Dinero: %d" % int(state.get(&"money")))
	if player != null:
		parts.append("Casco: %d/%d" % [player.hp, player.max_hp])
	return "   ·   ".join(parts)


func _build() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = NeonUi.hud_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04, 0.92)
	root.add_child(dim)

	_title = Label.new()
	_title.add_theme_font_size_override(&"font_size", 34)
	_title.add_theme_color_override(&"font_color", palette.primary)
	_title.position = Vector2(40.0, 24.0)
	root.add_child(_title)
	var subtitle := Label.new()
	subtitle.text = "Elige tu ruta: todos los caminos llevan al jefe"
	subtitle.add_theme_color_override(&"font_color", palette.text_dim)
	subtitle.add_theme_font_size_override(&"font_size", 18)
	subtitle.position = Vector2(42.0, 70.0)
	root.add_child(subtitle)
	_status = Label.new()
	_status.add_theme_font_size_override(&"font_size", 20)
	_status.add_theme_color_override(&"font_color", palette.accent)
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.position = Vector2(-40.0, 30.0)
	root.add_child(_status)

	_view = MapView.new()
	_view.anchor_left = 0.5
	_view.anchor_right = 0.5
	_view.anchor_top = 0.0
	_view.anchor_bottom = 1.0
	_view.offset_left = -480.0
	_view.offset_right = 480.0
	_view.offset_top = 100.0
	_view.offset_bottom = -40.0
	_view.node_picked.connect(_on_node_picked)
	_view.focus_node_changed.connect(_on_focus_changed)
	root.add_child(_view)

	root.add_child(_build_legend(palette))

	_info_panel = PanelContainer.new()
	_info_panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(palette.primary, 0.8, 8))
	_info_panel.anchor_left = 1.0
	_info_panel.anchor_right = 1.0
	_info_panel.anchor_top = 1.0
	_info_panel.anchor_bottom = 1.0
	_info_panel.offset_left = -360.0
	_info_panel.offset_right = -30.0
	_info_panel.offset_top = -210.0
	_info_panel.offset_bottom = -40.0
	root.add_child(_info_panel)
	var info := VBoxContainer.new()
	info.add_theme_constant_override(&"separation", 8)
	_info_panel.add_child(_padded(info))
	_info_name = Label.new()
	_info_name.add_theme_font_size_override(&"font_size", 22)
	info.add_child(_info_name)
	_info_text = Label.new()
	_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_text.custom_minimum_size = Vector2(300.0, 0.0)
	_info_text.add_theme_font_size_override(&"font_size", 17)
	info.add_child(_info_text)
	var keys := Label.new()
	keys.text = "Clic o ←/→ + Enter"
	keys.add_theme_font_size_override(&"font_size", 14)
	keys.add_theme_color_override(&"font_color", palette.text_dim)
	info.add_child(keys)


func _build_legend(palette: NeonPalette) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(palette.primary, 0.4, 8))
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -260.0
	panel.offset_right = -30.0
	panel.offset_top = 120.0
	panel.offset_bottom = 470.0
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 6)
	panel.add_child(_padded(list))
	var heading := Label.new()
	heading.text = "Leyenda"
	heading.add_theme_color_override(&"font_color", palette.text_dim)
	list.add_child(heading)
	for type: MapNode.Type in LEGEND_TYPES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		var icon := MapLegendIcon.new()
		icon.type = type
		row.add_child(icon)
		var label := Label.new()
		label.text = MapNode.type_name(type)
		label.add_theme_color_override(&"font_color", MapView.TYPE_COLORS.get(type, palette.text))
		row.add_child(label)
		list.add_child(row)
	return panel


func _padded(content: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 14)
	margin.add_child(content)
	return margin
