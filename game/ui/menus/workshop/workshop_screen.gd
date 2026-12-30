class_name WorkshopScreen
extends CanvasLayer
## Map workshop node: the player pays for up to Workshop.services_per_visit
## different services (repair the hull, raise its maximum, upgrade a card of the
## deck, or tune a stat), or leaves without buying. Runs while the game is paused.
## Built in code, like MapScreen. The rules live in Workshop; the run calls:
##   screen.open(workshop, player, card_hand, price_multiplier)
##   var result: StringName = await screen.finished   # last service paid: &"repair", &"hull_raise", &"upgrade", a WorkshopUpgrade id, or &"none"

signal finished(result: StringName)

const CARD_VIEW_SCENE: PackedScene = preload("res://ui/cards/card_view.tscn")
const COLUMNS: int = 4
const COLOR: Color = Color(0.35, 1.0, 0.5)

var is_open: bool = false
## What the last visit did, in Spanish (the run shows it as a banner).
var last_message: String = ""

var _workshop: Workshop
var _player: Player
var _card_hand: CardHand
var _title: Label
var _text: Label
var _services: GridContainer
var _repair_button: Button
var _hull_raise_button: Button
var _upgrade_button: Button
## One per Workshop.upgrades entry, same order.
var _stat_buttons: Array[Button] = []
var _cards_scroll: ScrollContainer
var _cards: GridContainer
var _back_button: Button
var _leave_button: Button
## Same multiplier as the shop's prices (items, talents, threat).
var _price_multiplier: float = 1.0
## Services paid in this visit, in order.
var _paid: Array[StringName] = []
## once_per_run services already paid (the screen lives as long as the run).
var _paid_once: Array[StringName] = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


func open(workshop: Workshop, player: Player, card_hand: CardHand, price_multiplier: float = 1.0) -> void:
	_workshop = workshop
	_player = player
	_card_hand = card_hand
	_price_multiplier = price_multiplier
	_paid.clear()
	last_message = ""
	_build_stat_buttons()
	is_open = true
	show()
	_show_services()


func get_money() -> int:
	var state: Node = get_node_or_null(^"/root/GameState")
	return int(state.get(&"money")) if state != null else 0


func get_repair_price() -> int:
	return _scaled(_workshop.get_repair_price(_get_floor()))


func get_hull_raise_price() -> int:
	return _scaled(_workshop.get_hull_raise_price(_get_floor()))


func get_upgrade_price() -> int:
	return _scaled(_workshop.get_upgrade_price(_get_floor()))


func get_stat_price(upgrade: WorkshopUpgrade) -> int:
	return _scaled(_workshop.get_stat_price(upgrade, _get_floor()))


## How many more services can be paid in this visit.
func get_services_left() -> int:
	return maxi(0, _workshop.services_per_visit - _paid.size())


## Closes: the visit is over, whatever was paid.
func leave() -> void:
	if is_open:
		Sfx.play(&"ui_click")
		_close()


## Repairs the hull (also what the repair button does).
## False if refused: hull full, already paid in this visit or not enough money.
func choose_repair() -> bool:
	if not _can_pay_for(&"repair") or _player == null or _player.hp >= _player.max_hp or not _pay(get_repair_price()):
		return false
	var restored: int = _workshop.repair(_player)
	Sfx.play(&"ui_click")
	_service_done(&"repair", "Casco reparado: +%d" % restored)
	return true


## Raises the max hull (also what the raise button does).
## False if already paid in this visit or not enough money.
func choose_hull_raise() -> bool:
	if not _can_pay_for(&"hull_raise") or _player == null or not _pay(get_hull_raise_price()):
		return false
	var added: int = _workshop.raise_hull(_player)
	Sfx.play(&"heal")
	_service_done(&"hull_raise", "Casco máximo: +%d" % added)
	return true


## Upgrades `card`. False if it cannot be upgraded or paid.
func choose_upgrade(card: CardData) -> bool:
	if not _can_pay_for(&"upgrade") or not get_upgradable().has(card) or not _pay(get_upgrade_price()):
		return false
	var upgraded: CardData = _workshop.upgrade_in(_card_hand, card)
	Sfx.play(&"ui_click")
	_service_done(&"upgrade", "Carta mejorada: %s" % upgraded.display_name)
	return true


## Pays a stat service (engines, fire rate...) for the rest of the run.
## False if refused: already paid, nothing to tune or not enough money.
func choose_stat(id: StringName) -> bool:
	var upgrade: WorkshopUpgrade = _workshop.find_upgrade(id) if _workshop != null else null
	if upgrade == null or not _can_pay_for(id) or _paid_once.has(id) \
			or upgrade.get_target(_player, _card_hand) == null or not _pay(get_stat_price(upgrade)):
		return false
	upgrade.apply(_player, _card_hand)
	if upgrade.once_per_run:
		_paid_once.append(id)
	Sfx.play(&"heal")
	_service_done(id, "%s: %s" % [upgrade.title, upgrade.effect_text])
	return true


## Cards shown in the upgrade list.
func get_upgradable() -> Array[CardData]:
	if _card_hand == null or _workshop == null:
		return []
	return _workshop.get_upgradable(_card_hand.collection)


## Each service is paid once per visit, up to services_per_visit.
func _can_pay_for(id: StringName) -> bool:
	return is_open and get_services_left() > 0 and not _paid.has(id)


func _get_floor() -> int:
	var state: Node = get_node_or_null(^"/root/GameState")
	return int(state.get(&"floor_number")) if state != null else 1


func _scaled(price: int) -> int:
	return roundi(float(price) * _price_multiplier)


## Takes the money. False (nothing changes) if there is not enough.
func _pay(price: int) -> bool:
	if get_money() < price:
		Sfx.play(&"card_reject")
		return false
	var state: Node = get_node_or_null(^"/root/GameState")
	if state != null:
		state.call(&"add_loot", -price, 0)
	return true


## Text and state of a service button. `blocked` = why it is useless now ("" = it is not).
func _set_service(id: StringName, button: Button, title: String, effect: String, price: int, blocked: String) -> void:
	var missing: int = price - get_money()
	if _paid.has(id):
		blocked = "Hecho"
	button.disabled = blocked != "" or missing > 0
	if blocked != "":
		button.text = "%s\n%s" % [title, blocked]
	elif missing > 0:
		button.text = "%s\n%s\n%d $ · te faltan %d $" % [title, effect, price, missing]
	else:
		button.text = "%s\n%s\n%d $" % [title, effect, price]


## Counts a paid service: back to the list, or out if it was the last one allowed.
func _service_done(id: StringName, message: String) -> void:
	_paid.append(id)
	last_message = message if last_message == "" else "%s · %s" % [last_message, message]
	if get_services_left() > 0:
		_show_services()
	else:
		_close()


func _close() -> void:
	is_open = false
	hide()
	finished.emit(&"none" if _paid.is_empty() else _paid.back())


func _show_services() -> void:
	_title.text = "Taller"
	var status: String = "Dinero: %d $. " % get_money()
	if _player != null:
		status += "Casco: %d/%d. " % [_player.hp, _player.max_hp]
	var left: int = get_services_left()
	if _paid.is_empty():
		status += "Puedes pagar %s." % ("un solo servicio" if left == 1 else "hasta %d servicios distintos" % left)
	else:
		status += "Puedes pagar %d más." % left
	_text.text = status
	_services.show()
	_cards_scroll.hide()
	_back_button.hide()
	_leave_button.show()
	var amount: int = _workshop.get_repair_amount(_player.max_hp) if _player != null else 0
	var hull_full: bool = _player == null or _player.hp >= _player.max_hp
	_set_service(&"repair", _repair_button, "Reparar casco", "+%d de casco" % amount, get_repair_price(),
			"Casco completo" if hull_full else "")
	_set_service(&"hull_raise", _hull_raise_button, "Aumentar casco", "+%d de casco máximo" % _workshop.hull_raise,
			get_hull_raise_price(), "No hay nave" if _player == null else "")
	_set_service(&"upgrade", _upgrade_button, "Mejorar una carta", _workshop.describe_upgrade(), get_upgrade_price(),
			"Nada que mejorar" if get_upgradable().is_empty() else "")
	for index: int in _stat_buttons.size():
		var upgrade: WorkshopUpgrade = _workshop.upgrades[index]
		var effect: String = upgrade.effect_text
		var change: String = upgrade.describe_change(_player, _card_hand)
		if change != "":
			effect += "\n" + change
		var blocked: String = ""
		if upgrade.get_target(_player, _card_hand) == null:
			blocked = "No disponible"
		elif _paid_once.has(upgrade.id):
			blocked = "Ya instalado"
		_set_service(upgrade.id, _stat_buttons[index], upgrade.title, effect, get_stat_price(upgrade), blocked)
	var buttons: Array[Control] = [_repair_button, _hull_raise_button, _upgrade_button]
	buttons.append_array(_stat_buttons)
	buttons.append(_leave_button)
	if _paid.is_empty():
		NeonUi.stagger_in(buttons, 0.05)
	for button: Button in buttons:
		if not button.disabled:
			button.grab_focus()
			break


## The stat services are data, so their buttons are made for each workshop.
func _build_stat_buttons() -> void:
	for button: Button in _stat_buttons:
		_services.remove_child(button)
		button.queue_free()
	_stat_buttons.clear()
	for upgrade: WorkshopUpgrade in _workshop.upgrades:
		var button: Button = _service_button(upgrade.color)
		button.pressed.connect(choose_stat.bind(upgrade.id))
		_stat_buttons.append(button)


func _show_cards() -> void:
	_text.text = "Elige la carta a mejorar (%s) · %d $" % [_workshop.describe_upgrade(), get_upgrade_price()]
	_services.hide()
	_leave_button.hide()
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

	_services = GridContainer.new()
	_services.columns = COLUMNS
	_services.add_theme_constant_override(&"h_separation", 24)
	_services.add_theme_constant_override(&"v_separation", 24)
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
	_leave_button = Button.new()
	_leave_button.text = "Seguir la ruta  →"
	_leave_button.custom_minimum_size = Vector2(300.0, 48.0)
	_leave_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_leave_button.add_theme_font_size_override(&"font_size", 20)
	_leave_button.pressed.connect(leave)
	layout.add_child(_leave_button)


func _service_button(color: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(330.0, 160.0)
	button.add_theme_font_size_override(&"font_size", 21)
	button.add_theme_stylebox_override(&"normal", NeonUi.panel_style(color, 0.7, 10))
	button.add_theme_stylebox_override(&"hover", NeonUi.panel_style(color, 1.0, 10))
	button.add_theme_stylebox_override(&"focus", NeonUi.panel_style(color, 1.0, 10))
	button.add_theme_color_override(&"font_color", color.lightened(0.3))
	_services.add_child(button)
	return button
