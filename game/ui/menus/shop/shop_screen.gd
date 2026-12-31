class_name ShopScreen
extends CanvasLayer
## Full-screen shop of the map's shop node: three rows on the screen
##   · punch cards for the deck (they look like the cards in the hand),
##   · items, each with its own icon in its rarity mount (never as cards),
##   · services: repair the hull, raise its maximum, take a card out of the deck,
## and a button to leave. Taking a card out opens the deck over the shop to
## pick which one. Runs while the game is paused. Knows nothing of the rules:
## the Shop node owns the stock and the prices, this screen only asks it.

const CARD_VIEW_SCENE: PackedScene = preload("res://ui/cards/card_view.tscn")
const SHOP_COLOR: Color = Color(1.0, 0.85, 0.3)
const ITEM_TILE_SIZE: Vector2 = Vector2(480.0, 150.0)
const DECK_COLUMNS: int = 5

var is_open: bool = false
var shop: Shop

var _root: Control
var _title: Label
var _status: Label
var _cards_row: HBoxContainer
var _items_row: HBoxContainer
var _repair_button: Button
var _hull_raise_button: Button
var _removal_button: Button
var _leave_button: Button
var _message: Label
var _deck_overlay: Control
var _deck_grid: GridContainer
var _deck_hint: Label
## Price labels under each card and item, kept to refresh them.
var _card_views: Array[CardView] = []
var _card_prices: Array[Label] = []
var _item_tiles: Array[ShopItemTile] = []
var _item_prices: Array[Label] = []


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	hide()


func bind(new_shop: Shop) -> void:
	shop = new_shop


func open() -> void:
	is_open = true
	_title.text = "Mercader · Piso %d" % shop.floor_number
	_message.text = ""
	_deck_overlay.hide()
	_fill_cards()
	_fill_items()
	refresh()
	show()
	var animated: Array[Control] = []
	for view: CardView in _card_views:
		animated.append(view)
	for tile: ShopItemTile in _item_tiles:
		animated.append(tile)
	animated.append(_repair_button)
	animated.append(_hull_raise_button)
	animated.append(_removal_button)
	animated.append(_leave_button)
	NeonUi.stagger_in.call_deferred(animated, 0.05)
	Sfx.play(&"merchant_arrive")
	_leave_button.grab_focus.call_deferred()


func close() -> void:
	is_open = false
	_deck_overlay.hide()
	hide()


## Updates prices, sold marks, buttons and money after every purchase.
func refresh() -> void:
	if shop == null:
		return
	var palette: NeonPalette = NeonPalette.current()
	_status.text = _status_text()
	for i: int in _card_views.size():
		var reason: String = shop.card_block_reason(i)
		_set_price(_card_prices[i], shop.get_card_price(i), reason, shop.cards_sold[i], "VENDIDA")
		_card_views[i].modulate.a = 0.25 if shop.cards_sold[i] else (1.0 if reason == "" else 0.6)
		_card_views[i].disabled = shop.cards_sold[i]
	for i: int in _item_tiles.size():
		var reason: String = shop.item_block_reason(i)
		_set_price(_item_prices[i], shop.get_item_price(i), reason, shop.items_sold[i], "VENDIDO")
		if shop.is_free_item(i) and not shop.items_sold[i]:
			_item_prices[i].text = "GRATIS · Socio"
			_item_prices[i].add_theme_color_override(&"font_color", NeonPalette.current().heal)
		_item_tiles[i].set_sold(shop.items_sold[i])
		_item_tiles[i].modulate.a = 1.0 if reason == "" or shop.items_sold[i] else 0.6
	var repair_reason: String = shop.repair_block_reason()
	_repair_button.text = "Reparar casco  +%d\n%s" % [shop.config.repair_amount,
			_price_text(shop.get_repair_price(), repair_reason)]
	_repair_button.modulate.a = 1.0 if repair_reason == "" else 0.55
	var raise_reason: String = shop.hull_raise_block_reason()
	_hull_raise_button.text = "Aumentar casco máximo  +%d\n%s" % [shop.config.hull_raise_amount,
			_price_text(shop.get_hull_raise_price(), raise_reason)]
	_hull_raise_button.modulate.a = 1.0 if raise_reason == "" else 0.55
	var removal_reason: String = shop.removal_block_reason()
	_removal_button.text = "Quitar una carta del mazo\n%s" % _price_text(shop.get_removal_price(), removal_reason)
	_removal_button.modulate.a = 1.0 if removal_reason == "" else 0.55
	_message.add_theme_color_override(&"font_color", palette.text_dim)


## The deck view (taking a card out) is open.
func is_choosing_removal() -> bool:
	return _deck_overlay.visible


## Opens the deck to pick the card to take out (the service button does it).
func open_removal() -> void:
	var reason: String = shop.removal_block_reason()
	if reason != "":
		_refuse(reason)
		return
	for child: Node in _deck_grid.get_children():
		child.queue_free()
	var first: CardView = null
	for card: CardData in _sorted_deck():
		var view: CardView = CARD_VIEW_SCENE.instantiate()
		_deck_grid.add_child(view)
		view.set_card(card)
		view.pressed.connect(_on_removal_picked.bind(card))
		if first == null:
			first = view
	_deck_hint.text = "Elige la tarjeta que sale del mazo · %d $" % shop.get_removal_price()
	_deck_overlay.show()
	NeonUi.pop_in(_deck_overlay.get_child(1) as Control)
	if first != null:
		first.grab_focus.call_deferred()


func close_removal() -> void:
	_deck_overlay.hide()
	_removal_button.grab_focus()


func get_card_views() -> Array[CardView]:
	return _card_views


func get_item_tiles() -> Array[ShopItemTile]:
	return _item_tiles


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	# Esc closes the deck view; it never opens the pause menu over the shop.
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _deck_overlay.visible:
			close_removal()


func _on_card_pressed(index: int) -> void:
	var reason: String = shop.card_block_reason(index)
	if reason != "" or not shop.buy_card(index):
		_refuse(reason)
		return
	Sfx.play(&"card_draw")
	_say("%s entra en tu mazo." % shop.cards[index].display_name)


func _on_item_pressed(index: int) -> void:
	var reason: String = shop.item_block_reason(index)
	if reason != "" or not shop.buy_item(index):
		_refuse(reason)
		return
	Sfx.play(&"item_pickup")
	_say("Compraste %s." % shop.items[index].display_name)


func _on_repair_pressed() -> void:
	var reason: String = shop.repair_block_reason()
	if reason != "" or not shop.buy_repair():
		_refuse(reason)
		return
	Sfx.play(&"heal")
	_say("Casco reparado.")


func _on_hull_raise_pressed() -> void:
	var reason: String = shop.hull_raise_block_reason()
	if reason != "" or not shop.buy_hull_raise():
		_refuse(reason)
		return
	Sfx.play(&"heal")
	_say("Casco máximo +%d." % shop.config.hull_raise_amount)


func _on_removal_pressed() -> void:
	open_removal()


func _on_removal_picked(card: CardData) -> void:
	if not shop.remove_card(card):
		_refuse(shop.removal_block_reason())
		return
	Sfx.play(&"scrap_pickup")
	close_removal()
	_say("%s salió de tu mazo." % card.display_name)


func _on_leave_pressed() -> void:
	shop.leave()


func _refuse(reason: String) -> void:
	Sfx.play(&"card_reject")
	_message.text = reason
	_message.add_theme_color_override(&"font_color", NeonPalette.current().danger)


func _say(text: String) -> void:
	Sfx.play(&"reward_claim", -6.0)
	_message.text = text
	_message.add_theme_color_override(&"font_color", SHOP_COLOR)


func _status_text() -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("Dinero: %d $" % shop.get_money())
	if shop.player != null:
		parts.append("Casco: %d/%d" % [shop.player.hp, shop.player.max_hp])
	parts.append("Mazo: %d cartas" % shop.get_deck().size())
	return "   ·   ".join(parts)


func _price_text(price: int, reason: String) -> String:
	if reason == "" or reason.begins_with("Te faltan"):
		return "%d $" % price
	return reason


func _set_price(label: Label, price: int, reason: String, sold: bool, sold_text: String) -> void:
	var palette: NeonPalette = NeonPalette.current()
	if sold:
		label.text = sold_text
		label.add_theme_color_override(&"font_color", palette.text_dim)
		return
	label.text = "%d $" % price
	label.add_theme_color_override(&"font_color", SHOP_COLOR if reason == "" else palette.danger)


## Deck sorted by name, so copies sit together.
func _sorted_deck() -> Array[CardData]:
	var deck: Array[CardData] = shop.get_deck().duplicate()
	deck.sort_custom(func(a: CardData, b: CardData) -> bool: return a.display_name < b.display_name)
	return deck


func _fill_cards() -> void:
	for child: Node in _cards_row.get_children():
		child.queue_free()
	_card_views.clear()
	_card_prices.clear()
	for i: int in shop.cards.size():
		var column := _column()
		var view: CardView = CARD_VIEW_SCENE.instantiate()
		column.add_child(view)
		view.set_card(shop.cards[i])
		view.pressed.connect(_on_card_pressed.bind(i))
		var price := _price_label()
		column.add_child(price)
		_cards_row.add_child(column)
		_card_views.append(view)
		_card_prices.append(price)
	if shop.cards.is_empty():
		_cards_row.add_child(_empty_label("No quedan tarjetas a la venta"))


func _fill_items() -> void:
	for child: Node in _items_row.get_children():
		child.queue_free()
	_item_tiles.clear()
	_item_prices.clear()
	for i: int in shop.items.size():
		var column := _column()
		var tile := ShopItemTile.new()
		tile.custom_minimum_size = ITEM_TILE_SIZE
		column.add_child(tile)
		tile.set_item(shop.items[i])
		tile.pressed.connect(_on_item_pressed.bind(i))
		var price := _price_label()
		column.add_child(price)
		_items_row.add_child(column)
		_item_tiles.append(tile)
		_item_prices.append(price)
	if shop.items.is_empty():
		_items_row.add_child(_empty_label("Ya tienes todos los objetos que vendo"))


func _build() -> void:
	var palette: NeonPalette = NeonPalette.current()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = NeonUi.hud_theme()
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04)  # Opaque: the HUD behind must not show under the title.
	_root.add_child(dim)

	_title = Label.new()
	_title.add_theme_font_size_override(&"font_size", 34)
	_title.add_theme_color_override(&"font_color", SHOP_COLOR)
	_title.position = Vector2(40.0, 24.0)
	_root.add_child(_title)
	var subtitle := Label.new()
	subtitle.text = "Sin combate: gasta tu dinero antes de seguir la ruta"
	subtitle.add_theme_color_override(&"font_color", palette.text_dim)
	subtitle.add_theme_font_size_override(&"font_size", 18)
	subtitle.position = Vector2(42.0, 70.0)
	_root.add_child(subtitle)
	_status = Label.new()
	_status.add_theme_font_size_override(&"font_size", 20)
	_status.add_theme_color_override(&"font_color", palette.accent)
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.position = Vector2(-40.0, 30.0)
	_root.add_child(_status)

	var layout := VBoxContainer.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.offset_top = 112.0
	layout.offset_bottom = -20.0
	layout.add_theme_constant_override(&"separation", 10)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(layout)

	layout.add_child(_section_label("Tarjetas perforadas · entran en tu mazo", palette.primary))
	_cards_row = _row()
	layout.add_child(_cards_row)
	layout.add_child(_section_label("Objetos · pasivos para toda la partida", palette.secondary))
	_items_row = _row()
	layout.add_child(_items_row)
	layout.add_child(_section_label("Servicios del taller", palette.heal))
	var services := _row()
	layout.add_child(services)
	_repair_button = _service_button(palette.heal)
	_repair_button.pressed.connect(_on_repair_pressed)
	services.add_child(_repair_button)
	_hull_raise_button = _service_button(palette.primary)
	_hull_raise_button.pressed.connect(_on_hull_raise_pressed)
	services.add_child(_hull_raise_button)
	_removal_button = _service_button(palette.danger)
	_removal_button.pressed.connect(_on_removal_pressed)
	services.add_child(_removal_button)

	_message = Label.new()
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override(&"font_size", 18)
	_message.custom_minimum_size = Vector2(0.0, 26.0)
	layout.add_child(_message)
	_leave_button = Button.new()
	_leave_button.text = "Seguir la ruta  →"
	_leave_button.custom_minimum_size = Vector2(300.0, 48.0)
	_leave_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_leave_button.add_theme_font_size_override(&"font_size", 20)
	_leave_button.add_theme_stylebox_override(&"normal", NeonUi.card_style(palette.primary))
	_leave_button.add_theme_stylebox_override(&"hover", NeonUi.card_style(palette.text))
	_leave_button.add_theme_stylebox_override(&"focus", NeonUi.card_style(palette.text))
	_leave_button.pressed.connect(_on_leave_pressed)
	layout.add_child(_leave_button)

	_build_deck_overlay(palette)


func _build_deck_overlay(palette: NeonPalette) -> void:
	_deck_overlay = Control.new()
	_deck_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deck_overlay.hide()
	_root.add_child(_deck_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.02, 0.9)
	_deck_overlay.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(palette.danger, 0.8, 10))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 60.0
	panel.offset_right = -60.0
	panel.offset_top = 50.0
	panel.offset_bottom = -50.0
	_deck_overlay.add_child(panel)
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	margin.add_child(box)
	_deck_hint = Label.new()
	_deck_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deck_hint.add_theme_font_size_override(&"font_size", 24)
	_deck_hint.add_theme_color_override(&"font_color", palette.danger.lightened(0.3))
	box.add_child(_deck_hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_deck_grid = GridContainer.new()
	_deck_grid.columns = DECK_COLUMNS
	_deck_grid.add_theme_constant_override(&"h_separation", 14)
	_deck_grid.add_theme_constant_override(&"v_separation", 14)
	center.add_child(_deck_grid)
	var cancel := Button.new()
	cancel.text = "Cancelar (Esc)"
	cancel.custom_minimum_size = Vector2(240.0, 44.0)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(close_removal)
	box.add_child(cancel)


func _section_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 19)
	label.add_theme_color_override(&"font_color", color)
	return label


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 24)
	return row


func _column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 4)
	return column


func _price_label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 20)
	return label


func _empty_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", NeonPalette.current().text_dim)
	return label


func _service_button(color: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(330.0, 64.0)
	button.add_theme_font_size_override(&"font_size", 18)
	button.add_theme_stylebox_override(&"normal", NeonUi.card_style(color.darkened(0.2)))
	button.add_theme_stylebox_override(&"hover", NeonUi.card_style(color.lightened(0.3)))
	button.add_theme_stylebox_override(&"focus", NeonUi.card_style(color.lightened(0.3)))
	button.add_theme_stylebox_override(&"pressed", NeonUi.card_style(color))
	return button
