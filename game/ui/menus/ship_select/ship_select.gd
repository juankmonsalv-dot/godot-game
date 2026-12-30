extends Control
## Ship selection before a run, on the command bridge (Juan picked the holo table for it,
## 2026-12-21): the chosen ship is projected over the table, the consoles at the sides show
## its stats and ability, and every ship of the catalog waits along the table's rim.
## Picking a ship projects it; picking it again (or DESPEGAR) stores it in Game.selected_ship
## and starts the run. Esc / Volver goes back to the main menu.
## At the top, the stages: locked ones show a padlock and the boss key that opens them;
## picking an open one sets Game.start_stage. Under them, the projected ship's threat
## levels (ThreatPicker, Game.threat_level): only from stage 1, so picking a later stage
## goes back to level 0 and picking a level goes back to stage 1. "Árbol de talentos" opens the ship's
## TalentTreeScreen; the stats shown include the nodes bought.

const ShipHologram := preload("res://ui/menus/ship_select/ship_hologram.gd")
const MenuFrame := preload("res://ui/menus/main_menu/menu_frame.gd")
const PANEL_WIDTH: float = 340.0
const PICK_SIZE: Vector2 = Vector2(150.0, 124.0)
const PICK_SPACING: float = 180.0
## Middle and half width of the table's glass, from the centre of the screen (bridge texels).
const TABLE_CENTER := Vector2(0.0, 144.0)
const TABLE_HALF_WIDTH: float = 284.0
## Bars are relative to these values (the strongest ship fills about 90 %).
const BAR_MAX_HP: float = 540.0
const BAR_MAX_SPEED: float = 380.0
const BAR_MAX_DPS: float = 300.0
const BAR_CELLS: int = 18
const LAUNCH_TIME: float = 0.55

const STAGE_SIZE: Vector2 = Vector2(280.0, 74.0)

@export var catalog: ShipCatalog = preload("res://data/ships/ship_catalog.tres")
@export var stage_keys: StageKeyCatalog = preload("res://data/meta/stage_keys.tres")

var _buttons: Array[Button] = []
var _stage_buttons: Array[Button] = []
var _tree_buttons: Array[Button] = []
var _tree: TalentTreeScreen
var _ships: Array[ShipData] = []
var _picks: Array[Node2D] = []
## The padlock over each ship, null when it is open.
var _locks: Array[KeyIcon] = []
var _selected: int = -1
var _hologram: Node2D
var _stats := VBoxContainer.new()
var _systems := VBoxContainer.new()
var _frames: Array[Control] = []
var _launching: bool = false
var _threat: ThreatPicker

@onready var _bridge: Sprite2D = $Bridge
@onready var _back_button: Button = %BackButton
@onready var _launch_button: Button = %LaunchButton


func _ready() -> void:
	theme = theme.duplicate()
	theme.default_font = NeonUi.PIXEL_FONT
	($Backdrop as PixelBackdrop).show_scene(&"spiral_galaxy")
	_back_button.pressed.connect(_go_back)
	_launch_button.pressed.connect(_launch)
	_add_stage_row()
	_threat = ThreatPicker.new()
	_threat.name = "Threat"
	_threat.wanted = Game.threat_level
	add_child(_threat)
	_threat.level_picked.connect(_on_threat_picked)
	ShipTalents.refund_legacy(get_node_or_null(^"/root/Profile"))
	_hologram = ShipHologram.new()
	_hologram.name = "Hologram"
	add_child(_hologram)
	for panel: VBoxContainer in [_stats, _systems]:
		panel.custom_minimum_size.x = PANEL_WIDTH
		panel.add_theme_constant_override(&"separation", 7)
		var frame := MenuFrame.new(panel)
		add_child(frame)
		add_child(panel)
		_frames.append(frame)
	_add_picks()
	resized.connect(_layout)
	_layout()
	if not _buttons.is_empty():
		_project(_first_open(), false)
		_buttons[_selected].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _tree != null or _launching:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


## One per ship, in the catalog's order; locked ships are disabled.
func get_ship_buttons() -> Array[Button]:
	return _buttons


func get_stage_buttons() -> Array[Button]:
	return _stage_buttons


func get_tree_buttons() -> Array[Button]:
	return _tree_buttons


## The projected ship's threat levels.
func get_threat_picker() -> ThreatPicker:
	return _threat


## The ship projected on the table.
func get_projected_ship() -> ShipData:
	return _ships[_selected] if _selected >= 0 else null


## Opens the ship's talent tree over the bridge.
func open_tree(ship: ShipData) -> TalentTreeScreen:
	if _tree != null:
		_tree.queue_free()
	_tree = TalentTreeScreen.new()
	_tree.name = "TalentTree"
	add_child(_tree)
	_tree.open(ship)
	_tree.closed.connect(_on_tree_closed.bind(ship))
	return _tree


func _on_tree_closed(ship: ShipData) -> void:
	_tree = null
	_fill_consoles()
	for button: Button in _tree_buttons:
		if button.name == "Tree_" + String(ship.id) and button.visible:
			button.grab_focus()


## Picks the start stage (ignored if it is locked).
func pick_stage(stage: int) -> void:
	if stage_keys != null and not stage_keys.is_stage_open(get_node_or_null(^"/root/Profile"), stage):
		return
	Game.start_stage = stage
	for i: int in _stage_buttons.size():
		_stage_buttons[i].set_pressed_no_signal(i + 1 == stage)
	if stage > 1 and _threat != null:
		_threat.pick(0)


func _on_threat_picked(level: int) -> void:
	Game.threat_level = level
	if level > 0 and Game.start_stage > 1:
		pick_stage(1)


func pick(ship: ShipData) -> void:
	Game.selected_ship = ship
	Game.change_screen("run")


func _go_back() -> void:
	Game.change_screen("main_menu")


## The projected ship takes off and the run starts.
func _launch() -> void:
	if _launching or _selected < 0 or _buttons[_selected].disabled:
		return
	_launching = true
	Sfx.play(&"ship_launch")
	await _hologram.launch(LAUNCH_TIME)
	pick(_ships[_selected])


func _first_open() -> int:
	for i: int in _buttons.size():
		if not _buttons[i].disabled and (Game.selected_ship == null or Game.selected_ship.id == _ships[i].id):
			return i
	return 0


func _add_picks() -> void:
	var profile: Node = get_node_or_null(^"/root/Profile")
	for ship: ShipData in catalog.ships:
		if ship == null:
			continue
		var index: int = _ships.size()
		_ships.append(ship)
		var button := Button.new()
		button.name = String(ship.id)
		button.size = PICK_SIZE
		button.disabled = not ShipCatalog.is_open(ship, profile, Game.is_test_mode)
		button.text = ship.display_name
		var box := StyleBoxEmpty.new()
		box.content_margin_top = PICK_SIZE.y - 30.0
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
			button.add_theme_stylebox_override(state, box)
		var color: Color = ship.color if not button.disabled else ShipHologram.LOCKED
		for state: StringName in [&"font_color", &"font_disabled_color"]:
			button.add_theme_color_override(state, Color(color, 0.9))
		for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
			button.add_theme_color_override(state, color.lightened(0.5))
		button.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		button.add_theme_constant_override(&"outline_size", 8)
		button.add_theme_font_size_override(&"font_size", 24)
		button.pressed.connect(_on_pick_pressed.bind(index))
		button.focus_entered.connect(_on_pick_focused.bind(index))
		button.gui_input.connect(_on_pick_input.bind(index))
		add_child(button)
		_buttons.append(button)
		var pick_art: Node2D = ShipHologram.new()
		pick_art.mini = true
		pick_art.ship = ship
		pick_art.locked = button.disabled
		pick_art.position = Vector2(PICK_SIZE.x * 0.5, 42.0)
		pick_art.show_behind_parent = true
		button.add_child(pick_art)
		_picks.append(pick_art)
		var lock: KeyIcon = null
		if button.disabled:
			lock = KeyIcon.new()
			lock.locked = true
			lock.size = Vector2(44.0, 44.0)
			lock.position = Vector2(PICK_SIZE.x * 0.5 - 22.0, 16.0)
			button.add_child(lock)
		_locks.append(lock)
		var won: int = ThreatLevels.highest_won(profile, ship)
		if won > 0 and not button.disabled:
			var emblem := ThreatEmblem.new()
			emblem.name = "Emblem"
			emblem.level = won
			emblem.size = Vector2(38.0, 38.0)
			button.add_child(emblem)


func _on_pick_pressed(index: int) -> void:
	if index == _selected:
		_launch()
	else:
		_project(index)


## Keyboard and gamepad: moving to a ship projects it. A click also gives focus, but there the
## press decides (project first, launch on the second one).
func _on_pick_focused(index: int) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_project(index)


## Locked ships do not send `pressed`, but a click still shows them and how to unlock them.
func _on_pick_input(event: InputEvent, index: int) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _buttons[index].disabled:
		_project(index)


func _project(index: int, with_sound: bool = true) -> void:
	if index == _selected or _launching:
		return
	_selected = index
	if with_sound:
		Sfx.play(&"holo_project")
	for i: int in _picks.size():
		_picks[i].selected = i == index
	_hologram.project(_ships[index], _buttons[index].disabled)
	_launch_button.visible = not _buttons[index].disabled
	_threat.show_ship(_ships[index], _buttons[index].disabled)
	_fill_consoles()


func _layout() -> void:
	var middle: Vector2 = size * 0.5
	var zoom: float = maxf(size.x / 1300.0, size.y / 540.0)
	_bridge.position = middle
	_bridge.scale = Vector2.ONE * zoom
	var table: Vector2 = middle + TABLE_CENTER * zoom
	_hologram.position = Vector2(table.x, table.y - 285.0)
	_hologram.beam_height = 262.0
	var half: float = TABLE_HALF_WIDTH * zoom - PICK_SIZE.x * 0.5
	var spacing: float = minf(PICK_SPACING, half * 2.0 / maxf(1.0, _buttons.size() - 1.0))
	for i: int in _buttons.size():
		var x: float = (i - (_buttons.size() - 1) * 0.5) * spacing
		# Along the front of the oval.
		var y: float = 66.0 * sqrt(maxf(0.0, 1.0 - pow(x / (half + PICK_SIZE.x), 2.0)))
		# With many ships the buttons get narrower, so none takes its neighbour's clicks.
		_buttons[i].size.x = minf(PICK_SIZE.x, spacing)
		_buttons[i].position = table + Vector2(x, y) - Vector2(_buttons[i].size.x * 0.5, 80.0)
		_picks[i].position.x = _buttons[i].size.x * 0.5
		if _locks[i] != null:
			_locks[i].position.x = _buttons[i].size.x * 0.5 - 22.0
		var emblem: Control = _buttons[i].get_node_or_null(^"Emblem") as Control
		if emblem != null:
			emblem.position = Vector2(_buttons[i].size.x * 0.5 + 22.0, 0.0)
	_threat.position = Vector2((size.x - ThreatPicker.WIDTH) * 0.5, 186.0)
	_stats.position = Vector2(48.0, 188.0)
	_systems.position = Vector2(size.x - PANEL_WIDTH - 48.0, 188.0)


## Fills both consoles with the projected ship.
func _fill_consoles() -> void:
	for panel: VBoxContainer in [_stats, _systems]:
		for child: Node in panel.get_children():
			panel.remove_child(child)
			child.queue_free()
		panel.size = Vector2(PANEL_WIDTH, 0.0)
	_tree_buttons.clear()
	var ship: ShipData = _ships[_selected]
	var locked: bool = _buttons[_selected].disabled
	var profile: Node = get_node_or_null(^"/root/Profile")
	var shown: ShipData = ShipTalents.apply_to_ship(ship, ShipTalents.get_owned(profile, ship))
	var tint: Color = ship.color if not locked else ShipHologram.LOCKED
	for frame: Control in _frames:
		frame.color = tint
		frame.queue_redraw()

	_add_label(_stats, ship.display_name.to_upper(), 40, tint)
	_add_label(_stats, ship.description, 18, Color(1, 1, 1, 0.8))
	var dps: float = shown.damage * shown.attack_speed
	for modifier: ProjectileModifier in shown.projectile_modifiers:
		dps *= (1.0 + modifier.extra_barrels) * (1.0 + modifier.extra_projectiles) * modifier.damage_multiplier
	dps *= 1.0 + ship.support_damage_ratio
	_add_bar(_stats, "Casco", shown.max_hp / BAR_MAX_HP, str(shown.max_hp), tint)
	_add_bar(_stats, "Velocidad", shown.move_speed / BAR_MAX_SPEED, str(roundi(shown.move_speed)), tint)
	_add_bar(_stats, "Daño/s", dps / BAR_MAX_DPS, str(roundi(dps)), tint)
	_add_label(_stats, "+ " + ship.advantage, 18, Color(0.5, 1.0, 0.6))
	_add_label(_stats, "- " + ship.disadvantage, 18, Color(1.0, 0.55, 0.5))
	var depth: int = profile.get_stat(ProfileStats.ship_best(ship.id, RunSummary.DEPTH)) if profile != null else 0
	if depth > 0:
		_add_label(_stats, "Récord sin fin: profundidad %d" % depth, 20, Color(0.85, 0.55, 1.0))

	if locked:
		_add_label(_systems, "NAVE BLOQUEADA", 24, Color(1, 0.8, 0.3))
		_add_label(_systems, ship.unlock_hint, 19, Color(1, 0.9, 0.65))
	_add_label(_systems, "ARMA", 17, Color(1, 1, 1, 0.55))
	_add_label(_systems, ship.weapon_name, 25, tint)
	if ship.ability != null:
		_add_label(_systems, "HABILIDAD · ESPACIO", 17, Color(1, 1, 1, 0.55))
		_add_label(_systems, ship.ability.display_name, 25, ship.ability.color if not locked else tint)
		_add_label(_systems, ship.ability.description, 18, Color(1, 1, 1, 0.8))
	if ship.starter_deck != null:
		_add_label(_systems, "MAZO INICIAL", 17, Color(1, 1, 1, 0.55))
		_add_label(_systems, "%d cartas" % ship.starter_deck.cards.size(), 22, Color(1, 1, 1, 0.9))
	# One tree button per ship; only the projected ship's is on the console.
	for other: ShipData in _ships:
		if other.talents.is_empty():
			continue
		var button := Button.new()
		button.name = "Tree_" + String(other.id)
		button.text = "Árbol de talentos  %d/%d" % [ShipTalents.get_spent(profile, other), ShipTalents.CAP]
		button.disabled = _buttons[_ships.find(other)].disabled
		button.visible = other == ship
		button.pressed.connect(open_tree.bind(other))
		button.add_theme_font_size_override(&"font_size", 21)
		_systems.add_child(button)
		_tree_buttons.append(button)


func _add_stage_row() -> void:
	if stage_keys == null:
		return
	var profile: Node = get_node_or_null(^"/root/Profile")
	if not stage_keys.is_stage_open(profile, Game.start_stage):
		Game.start_stage = 1
	var row := HBoxContainer.new()
	row.name = "Stages"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 16)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.offset_top = 84.0
	add_child(row)
	var group := ButtonGroup.new()
	for stage: int in range(1, StageKeyCatalog.STAGE_COUNT + 1):
		var key: StageKeyData = stage_keys.for_stage(stage)
		var open: bool = stage_keys.is_stage_open(profile, stage)
		var button := Button.new()
		button.name = "Stage%d" % stage
		button.custom_minimum_size = STAGE_SIZE
		button.toggle_mode = true
		button.button_group = group
		button.disabled = not open
		button.button_pressed = stage == Game.start_stage
		button.pressed.connect(pick_stage.bind(stage))
		row.add_child(button)
		_stage_buttons.append(button)
		var line := HBoxContainer.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override(&"separation", 10)
		button.add_child(line)
		var color: Color = key.color if key != null else Color(0.4, 0.9, 1.0)
		if key != null:
			var icon := KeyIcon.new()
			icon.color = color
			icon.locked = not open
			icon.custom_minimum_size = Vector2(44.0, 44.0)
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(icon)
		var text := VBoxContainer.new()
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_theme_constant_override(&"separation", 0)
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(text)
		_add_label(text, "ETAPA %d" % stage, 22, color if open else Color(1, 1, 1, 0.45)).custom_minimum_size.x = 210.0
		_add_label(text, "Pisos " + stage_keys.floors_text(stage), 16, Color(1, 1, 1, 0.7 if open else 0.4)).custom_minimum_size.x = 210.0
		if key != null:
			var note: String = key.display_name if open else "Falta: " + key.display_name
			_add_label(text, note, 15, Color(color, 0.85) if open else Color(1, 0.8, 0.3)).custom_minimum_size.x = 210.0


func _add_label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override(&"outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


## A stat as a row of cells, like the gauges of the bridge.
func _add_bar(parent: Control, title: String, ratio: float, value: String, color: Color) -> void:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(PANEL_WIDTH, 26.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		var font: Font = NeonUi.PIXEL_FONT
		bar.draw_string(font, Vector2(0.0, 20.0), title, HORIZONTAL_ALIGNMENT_LEFT, 90.0, 19, Color(1, 1, 1, 0.8))
		bar.draw_string(font, Vector2(PANEL_WIDTH - 46.0, 20.0), value, HORIZONTAL_ALIGNMENT_RIGHT, 46.0, 21, Color.WHITE)
		var lit: int = clampi(roundi(ratio * BAR_CELLS), 1, BAR_CELLS)
		for i: int in BAR_CELLS:
			var cell := Rect2(92.0 + i * 11.0, 6.0, 8.0, 15.0)
			bar.draw_rect(cell, color.lerp(Color.WHITE, 0.35 * i / BAR_CELLS) if i < lit else Color(1, 1, 1, 0.1)))
	parent.add_child(bar)
