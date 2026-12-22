extends Control
## Ship selection before a run: one card per ship of the catalog (stats,
## weapon, ability, deck). Picking one stores it in Game.selected_ship and
## starts the run. Esc / Volver goes back to the main menu.
## Above the ships, the stages: locked ones show a padlock and the boss key
## that opens them; picking an open one sets Game.start_stage.
## Under each ship, "Árbol de talentos" opens its TalentTreeScreen; the card
## shows the stats with the nodes bought.

const CARD_SIZE: Vector2 = Vector2(300.0, 540.0)
const PREVIEW_HEIGHT: float = 100.0
const PREVIEW_RADIUS: float = 34.0
## Bars are relative to these values (the strongest ship fills about 90 %).
const BAR_MAX_HP: float = 9.0
const BAR_MAX_SPEED: float = 380.0
const BAR_MAX_DPS: float = 30.0

## Free space at the sides of the row of ships; more ships than fit scroll sideways.
const SCROLL_MARGIN: float = 80.0

const STAGE_SIZE: Vector2 = Vector2(300.0, 92.0)

@export var catalog: ShipCatalog = preload("res://data/ships/ship_catalog.tres")
@export var stage_keys: StageKeyCatalog = preload("res://data/meta/stage_keys.tres")

var _buttons: Array[Button] = []
var _stage_buttons: Array[Button] = []
var _tree_buttons: Array[Button] = []
var _tree: TalentTreeScreen

@onready var _scroll: ScrollContainer = %Scroll
@onready var _cards: HBoxContainer = %Cards
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_back_button.pressed.connect(_go_back)
	_add_stage_row()
	ShipTalents.refund_legacy(get_node_or_null(^"/root/Profile"))
	_add_cards()
	resized.connect(_fit_scroll)
	_cards.minimum_size_changed.connect(_fit_scroll)
	_fit_scroll()
	if not _buttons.is_empty():
		_buttons[0].grab_focus()
	var controls: Array[Control] = []
	controls.assign(_buttons)
	NeonUi.stagger_in.call_deferred(controls)


func _unhandled_input(event: InputEvent) -> void:
	if _tree != null:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


## The row takes the width of its cards, or the screen's when they do not fit.
func _fit_scroll() -> void:
	var wanted: Vector2 = _cards.get_combined_minimum_size()
	var width: float = minf(wanted.x, size.x - SCROLL_MARGIN)
	var bar: float = _scroll.get_h_scroll_bar().get_combined_minimum_size().y if wanted.x > width else 0.0
	_scroll.custom_minimum_size = Vector2(width, wanted.y + bar)


## The mouse wheel moves the row, one ship per notch.
func _input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if _tree != null or button == null or not button.pressed:
		return
	var step: int = roundi(_cards.size.x / maxi(1, _cards.get_child_count()))
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		step = -step
	elif button.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return
	if _scroll.get_global_rect().has_point(button.global_position):
		_scroll.scroll_horizontal += step
		get_viewport().set_input_as_handled()


func get_ship_buttons() -> Array[Button]:
	return _buttons


func get_stage_buttons() -> Array[Button]:
	return _stage_buttons


func get_tree_buttons() -> Array[Button]:
	return _tree_buttons


## Opens the ship's talent tree over the cards.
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
	_add_cards()
	for button: Button in _tree_buttons:
		if button.name == "Tree_" + String(ship.id):
			button.grab_focus()


## Picks the start stage (ignored if it is locked).
func pick_stage(stage: int) -> void:
	if stage_keys != null and not stage_keys.is_stage_open(get_node_or_null(^"/root/Profile"), stage):
		return
	Game.start_stage = stage
	for i: int in _stage_buttons.size():
		_stage_buttons[i].set_pressed_no_signal(i + 1 == stage)


func pick(ship: ShipData) -> void:
	Game.selected_ship = ship
	Game.change_screen("run")


func _go_back() -> void:
	Game.change_screen("main_menu")


func _add_cards() -> void:
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	_buttons.clear()
	_tree_buttons.clear()
	for ship: ShipData in catalog.ships:
		if ship != null:
			_add_card(ship)


func _add_card(ship: ShipData) -> void:
	var profile: Node = get_node_or_null(^"/root/Profile")
	var talents: Array[TalentNode] = ShipTalents.get_owned(profile, ship)
	var column := VBoxContainer.new()
	column.name = String(ship.id) + "_column"
	column.add_theme_constant_override(&"separation", 8)
	_cards.add_child(column)
	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	button.name = String(ship.id)
	button.disabled = not ShipCatalog.is_open(ship, get_node_or_null(^"/root/Profile"), Game.is_test_mode)
	button.pressed.connect(pick.bind(ship))
	column.add_child(button)
	_buttons.append(button)
	if not ship.talents.is_empty():
		var tree_button := Button.new()
		tree_button.name = "Tree_" + String(ship.id)
		tree_button.text = "Árbol de talentos  %d/%d" % [ShipTalents.get_spent(profile, ship), ShipTalents.CAP]
		tree_button.disabled = button.disabled
		tree_button.pressed.connect(open_tree.bind(ship))
		column.add_child(tree_button)
		_tree_buttons.append(tree_button)
	var shown: ShipData = ShipTalents.apply_to_ship(ship, talents)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 6)
	button.add_child(box)

	var preview := Control.new()
	preview.custom_minimum_size = Vector2(0.0, PREVIEW_HEIGHT)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(preview)
	var body := ShipBody.new()
	body.design = ship.design
	body.color = ship.color
	body.radius = PREVIEW_RADIUS
	body.rotation = -PI * 0.5
	body.position = Vector2(CARD_SIZE.x * 0.5 - 14.0, PREVIEW_HEIGHT * 0.5)
	preview.add_child(body)

	_add_label(box, ship.display_name.to_upper(), 26, ship.color, true)
	_add_label(box, ship.description, 13, Color(1, 1, 1, 0.7))
	var dps: float = shown.damage * shown.attack_speed
	for modifier: ProjectileModifier in shown.projectile_modifiers:
		dps *= (1.0 + modifier.extra_barrels) * (1.0 + modifier.extra_projectiles) * modifier.damage_multiplier
	dps *= 1.0 + ship.support_damage_ratio
	_add_bar(box, "Casco", shown.max_hp / BAR_MAX_HP, str(shown.max_hp), ship.color)
	_add_bar(box, "Velocidad", shown.move_speed / BAR_MAX_SPEED, str(roundi(shown.move_speed)), ship.color)
	_add_bar(box, "Daño/s", dps / BAR_MAX_DPS, str(roundi(dps)), ship.color)
	_add_label(box, "+ " + ship.advantage, 14, Color(0.5, 1.0, 0.6))
	_add_label(box, "- " + ship.disadvantage, 14, Color(1.0, 0.5, 0.45))
	_add_label(box, "Arma: " + ship.weapon_name, 14, Color(1, 1, 1, 0.9))
	if ship.ability != null:
		_add_label(box, "Habilidad [Espacio]: " + ship.ability.display_name, 15, ship.ability.color)
		_add_label(box, ship.ability.description, 13, Color(1, 1, 1, 0.7))
	if ship.starter_deck != null:
		_add_label(box, "Mazo inicial: %d cartas" % ship.starter_deck.cards.size(), 13, Color(1, 1, 1, 0.6))
	if button.disabled:
		_add_label(box, "Bloqueada: " + ship.unlock_hint, 14, Color(1, 0.8, 0.3))
		body.modulate = Color(0.25, 0.25, 0.3, 1.0)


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
	_scroll.get_parent().add_child(row)
	_scroll.get_parent().move_child(row, _scroll.get_index())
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
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override(&"separation", 10)
		button.add_child(line)
		var color: Color = key.color if key != null else Color(0.4, 0.9, 1.0)
		if key != null:
			var icon := KeyIcon.new()
			icon.color = color
			icon.locked = not open
			icon.custom_minimum_size = Vector2(60.0, 60.0)
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(icon)
		var text := VBoxContainer.new()
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_theme_constant_override(&"separation", 0)
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(text)
		_add_label(text, "ETAPA %d" % stage, 20, color if open else Color(1, 1, 1, 0.45)).custom_minimum_size.x = 200.0
		_add_label(text, "Pisos " + stage_keys.floors_text(stage), 13, Color(1, 1, 1, 0.7 if open else 0.4)).custom_minimum_size.x = 200.0
		if key != null:
			var note: String = key.display_name if open else "Falta: " + key.display_name
			_add_label(text, note, 12, Color(color, 0.85) if open else Color(1, 0.8, 0.3)).custom_minimum_size.x = 200.0


func _add_label(parent: Control, text: String, size: int, color: Color, centered: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(CARD_SIZE.x - 28.0, 0.0)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _add_bar(parent: Control, title: String, ratio: float, value: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var name_label: Label = _add_label(row, title, 13, Color(1, 1, 1, 0.75))
	name_label.custom_minimum_size = Vector2(84.0, 0.0)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = clampf(ratio, 0.05, 1.0)
	bar.custom_minimum_size = Vector2(140.0, 10.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.1)
	bar.add_theme_stylebox_override(&"fill", fill)
	bar.add_theme_stylebox_override(&"background", back)
	row.add_child(bar)
	var value_label: Label = _add_label(row, value, 13, Color(1, 1, 1, 0.9))
	value_label.custom_minimum_size = Vector2(40.0, 0.0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
