extends Control
## Ship selection before a run: one card per ship of the catalog (stats,
## weapon, ability, deck). Picking one stores it in Game.selected_ship and
## starts the run. Esc / Volver goes back to the main menu.

const CARD_SIZE: Vector2 = Vector2(300.0, 540.0)
const PREVIEW_HEIGHT: float = 100.0
const PREVIEW_RADIUS: float = 34.0
## Bars are relative to these values (the strongest ship fills about 90 %).
const BAR_MAX_HP: float = 9.0
const BAR_MAX_SPEED: float = 380.0
const BAR_MAX_DPS: float = 30.0

@export var catalog: ShipCatalog = preload("res://data/ships/ship_catalog.tres")

var _buttons: Array[Button] = []

@onready var _cards: HBoxContainer = %Cards
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_back_button.pressed.connect(_go_back)
	for ship: ShipData in catalog.ships:
		if ship != null:
			_add_card(ship)
	if not _buttons.is_empty():
		_buttons[0].grab_focus()
	var controls: Array[Control] = []
	controls.assign(_buttons)
	NeonUi.stagger_in.call_deferred(controls)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func get_ship_buttons() -> Array[Button]:
	return _buttons


func pick(ship: ShipData) -> void:
	Game.selected_ship = ship
	Game.change_screen("run")


func _go_back() -> void:
	Game.change_screen("main_menu")


func _add_card(ship: ShipData) -> void:
	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	button.name = String(ship.id)
	button.disabled = not ship.unlocked_by_default
	button.pressed.connect(pick.bind(ship))
	_cards.add_child(button)
	_buttons.append(button)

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
	var dps: float = ship.damage * ship.attack_speed
	for modifier: ProjectileModifier in ship.projectile_modifiers:
		dps *= 1.0 + modifier.extra_barrels
	_add_bar(box, "Casco", ship.max_hp / BAR_MAX_HP, str(ship.max_hp), ship.color)
	_add_bar(box, "Velocidad", ship.move_speed / BAR_MAX_SPEED, str(roundi(ship.move_speed)), ship.color)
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
