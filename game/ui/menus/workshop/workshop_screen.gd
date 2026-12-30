class_name WorkshopScreen
extends CanvasLayer
## Map workshop node: the player picks ONE service, repair the hull, raise
## its maximum or upgrade a card of the deck (then which card). Runs while the game is paused.
## Built in code, like MapScreen. The rules live in Workshop; the run calls:
##   screen.open(workshop, player, card_hand)
##   var result: StringName = await screen.finished   # &"repair", &"hull_raise", &"upgrade", &"none"

signal finished(result: StringName)

const CARD_VIEW_SCENE: PackedScene = preload("res://ui/cards/card_view.tscn")
const COLOR: Color = Color(0.35, 1.0, 0.5)

var is_open: bool = false
## What the last visit did, in Spanish (the run shows it as a banner).
var last_message: String = ""

var _workshop: Workshop
var _player: Player
var _card_hand: CardHand
var _title: Label
var _text: Label
var _services: HBoxContainer
var _repair_button: Button
var _hull_raise_button: Button
var _upgrade_button: Button
var _cards_scroll: ScrollContainer
var _cards: GridContainer
var _back_button: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


func open(workshop: Workshop, player: Player, card_hand: CardHand) -> void:
	_workshop = workshop
	_player = player
	_card_hand = card_hand
	is_open = true
	show()
	_show_services()


## Repairs the hull and closes (also what the repair button does).
func choose_repair() -> void:
	if not is_open:
		return
	var restored: int = _workshop.repair(_player)
	Sfx.play(&"ui_click")
	_close(&"repair", "Casco reparado: +%d" % restored)


## Raises the max hull and closes (also what the raise button does).
func choose_hull_raise() -> void:
	if not is_open:
		return
	var added: int = _workshop.raise_hull(_player)
	Sfx.play(&"heal")
	_close(&"hull_raise", "Casco máximo: +%d" % added)


## Upgrades `card` and closes. False if it cannot be upgraded.
func choose_upgrade(card: CardData) -> bool:
	if not is_open or _card_hand == null:
		return false
	var upgraded: CardData = _workshop.upgrade_in(_card_hand, card)
	if upgraded == null:
		return false
	Sfx.play(&"ui_click")
	_close(&"upgrade", "Carta mejorada: %s" % upgraded.display_name)
	return true


## Cards shown in the upgrade list.
func get_upgradable() -> Array[CardData]:
	if _card_hand == null or _workshop == null:
		return []
	return _workshop.get_upgradable(_card_hand.collection)


func _close(result: StringName, message: String) -> void:
	is_open = false
	last_message = message
	hide()
	finished.emit(result)


func _show_services() -> void:
	_title.text = "Taller"
	var hull: String = ""
	if _player != null:
		hull = "Casco: %d/%d. " % [_player.hp, _player.max_hp]
	_text.text = "%sElige un solo servicio antes de seguir." % hull
	_services.show()
	_cards_scroll.hide()
	_back_button.hide()
	var amount: int = _workshop.get_repair_amount(_player.max_hp) if _player != null else 0
	_repair_button.text = "Reparar casco\n+%d de casco" % amount
	_repair_button.disabled = _player == null or _player.hp >= _player.max_hp
	if _repair_button.disabled:
		_repair_button.text = "Reparar casco\nCasco completo"
	_hull_raise_button.text = "Aumentar casco\n+%d de casco máximo" % _workshop.hull_raise
	_hull_raise_button.disabled = _player == null
	var upgradable: int = get_upgradable().size()
	_upgrade_button.text = "Mejorar una carta\n%s" % _workshop.describe_upgrade()
	_upgrade_button.disabled = upgradable == 0
	if _upgrade_button.disabled:
		_upgrade_button.text = "Mejorar una carta\nNada que mejorar"
	if _repair_button.disabled and _hull_raise_button.disabled and _upgrade_button.disabled:
		# Nothing to do here: leave at once.
		_close.call_deferred(&"none", "Taller: nada que hacer")
		return
	var buttons: Array[Button] = [_repair_button, _hull_raise_button, _upgrade_button]
	NeonUi.stagger_in([_repair_button, _hull_raise_button, _upgrade_button] as Array[Control], 0.09)
	for button: Button in buttons:
		if not button.disabled:
			button.grab_focus()
			break


func _show_cards() -> void:
	_text.text = "Elige la carta a mejorar (%s)." % _workshop.describe_upgrade()
	_services.hide()
	_cards_scroll.show()
	_back_button.show()
	for child: Node in _cards.get_children():
		child.queue_free()
	var first: CardView = null
	for card: CardData in get_upgradable():
		var view: CardView = CARD_VIEW_SCENE.instantiate()
		_cards.add_child(view)
		view.set_card(card)
		view.tooltip_text = "%s → %s" % [card.display_name, _workshop.describe_upgrade()]
		view.pressed.connect(choose_upgrade.bind(card))
		if first == null:
			first = view
	if first != null:
		first.grab_focus.call_deferred()


func _build() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = NeonUi.hud_theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04, 0.9)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 22)
	center.add_child(layout)

	_title = Label.new()
	_title.add_theme_font_size_override(&"font_size", 36)
	_title.add_theme_color_override(&"font_color", COLOR)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_title)
	_text = Label.new()
	_text.add_theme_font_size_override(&"font_size", 19)
	_text.add_theme_color_override(&"font_color", palette.text_dim)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(_text)

	_services = HBoxContainer.new()
	_services.alignment = BoxContainer.ALIGNMENT_CENTER
	_services.add_theme_constant_override(&"separation", 28)
	layout.add_child(_services)
	_repair_button = _service_button(palette.heal)
	_repair_button.pressed.connect(choose_repair)
	_hull_raise_button = _service_button(palette.primary)
	_hull_raise_button.pressed.connect(choose_hull_raise)
	_upgrade_button = _service_button(palette.accent)
	_upgrade_button.pressed.connect(_show_cards)

	_cards_scroll = ScrollContainer.new()
	_cards_scroll.custom_minimum_size = Vector2(1000.0, 460.0)
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(_cards_scroll)
	_cards = GridContainer.new()
	_cards.columns = 5
	_cards.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_cards.add_theme_constant_override(&"h_separation", 16)
	_cards.add_theme_constant_override(&"v_separation", 16)
	_cards_scroll.add_child(_cards)

	_back_button = Button.new()
	_back_button.text = "Volver"
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(_show_services)
	layout.add_child(_back_button)


func _service_button(color: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(300.0, 140.0)
	button.add_theme_font_size_override(&"font_size", 22)
	button.add_theme_stylebox_override(&"normal", NeonUi.panel_style(color, 0.7, 10))
	button.add_theme_stylebox_override(&"hover", NeonUi.panel_style(color, 1.0, 10))
	button.add_theme_stylebox_override(&"focus", NeonUi.panel_style(color, 1.0, 10))
	button.add_theme_color_override(&"font_color", color.lightened(0.3))
	_services.add_child(button)
	return button
