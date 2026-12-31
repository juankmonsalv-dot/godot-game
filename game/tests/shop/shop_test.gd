extends SceneTree
## Automatic checks for the shop: stock (cards, one item per rarity slot, no
## owned items), prices by rarity and floor, buying cards and items, refusing
## without money, hull repair, removing a deck card (once per shop, never
## below the minimum deck), and the screen's buttons and leaving.
## Run: godot --headless --path game -s res://tests/shop/shop_test.gd
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"

var _failures: int = 0


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	RunMap.auto_pick = true
	var run: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	root.add_child(run)
	current_scene = run
	await process_frame
	await process_frame
	var shop: Shop = run.get_node("Shop")
	var screen: ShopScreen = run.get_node("ShopScreen")
	var hand: CardHand = run.get_node("CardHand")
	var inventory: ItemInventory = run.get_node("ItemInventory")
	var player: Player = run.get_node("Player")
	var state: Node = root.get_node("GameState")
	_check(shop != null and screen != null and shop.screen == screen, "the run has a shop and its screen")

	# Stock.
	shop.rng.seed = 5
	shop.stock(3, 1)
	_check(shop.cards.size() == 3, "three punch cards for sale (got %d)" % shop.cards.size())
	_check(shop.items.size() == 3, "three items for sale (got %d)" % shop.items.size())
	var rarities_ok: bool = shop.items.size() == 3 and shop.items[0].rarity <= shop.items[1].rarity \
			and shop.items[1].rarity <= shop.items[2].rarity and shop.items[2].rarity >= ItemData.Rarity.KEY \
			and shop.items[1].rarity >= ItemData.Rarity.UPGRADE
	_check(rarities_ok, "items sorted by rarity, with an upgrade and a key item or better")
	var price_ok: bool = shop.get_item_price(0) == shop.config.item_prices[shop.items[0].rarity] + 6
	_check(price_ok, "item price = rarity price + 2 per floor")
	_check(shop.get_card_price(0) == shop.config.card_prices[shop.cards[0].rarity] + 6, "card price = rarity price + 2 per floor")
	var owned_item: ItemData = shop.items[0]
	inventory.add_item(owned_item)
	var repeats: int = 0
	for s: int in 30:
		shop.rng.seed = 100 + s
		shop.stock(3, 1)
		if shop.items.has(owned_item):
			repeats += 1
	_check(repeats == 0, "the shop never sells an item the ship has")

	# Buying.
	shop.rng.seed = 5
	shop.stock(3, 1)
	state.call(&"reset")
	_check(shop.card_block_reason(0).begins_with("Te faltan"), "no money: the card says how much is missing")
	_check(not shop.buy_card(0) and not shop.buy_item(0), "no money: nothing is bought")
	state.call(&"add_loot", 1000, 0)
	var deck_before: int = hand.collection.size()
	var card: CardData = shop.cards[0]
	var card_price: int = shop.get_card_price(0)
	_check(shop.buy_card(0), "buying a card")
	_check(hand.collection.size() == deck_before + 1 and hand.collection.has(card), "the card goes into the deck")
	_check(int(state.get(&"money")) == 1000 - card_price, "the card costs its price")
	_check(not shop.buy_card(0) and shop.card_block_reason(0) == "Vendida", "a sold card cannot be bought again")
	var item: ItemData = shop.items[1]
	var item_price: int = shop.get_item_price(1)
	_check(shop.buy_item(1), "buying an item")
	_check(inventory.has_item(item.id), "the item goes into the inventory")
	_check(int(state.get(&"money")) == 1000 - card_price - item_price, "the item costs its price")
	_check(shop.items_sold[1] and not shop.buy_item(1), "a sold item cannot be bought again")

	# Repair.
	player.hp = player.max_hp
	_check(shop.repair_block_reason() == "Casco al máximo", "no repair with a full hull")
	player.hp = player.max_hp - 2 * Balance.HULL_UNIT
	var repair_price: int = shop.get_repair_price()
	_check(shop.buy_repair(), "repairing the hull")
	_check(player.hp == player.max_hp - Balance.HULL_UNIT, "a repair restores one block of hull")
	_check(shop.get_repair_price() > repair_price, "each repair costs more")

	# Max hull.
	var hull: int = player.hp
	var max_hull: int = player.max_hp
	var raise_price: int = shop.get_hull_raise_price()
	var money_before: int = int(state.get(&"money"))
	_check(raise_price == shop.config.hull_raise_price + shop.config.price_per_floor * 3, "max hull price")
	_check(shop.buy_hull_raise(), "raising the max hull")
	_check(player.max_hp == max_hull + Balance.HULL_UNIT and player.hp == hull + Balance.HULL_UNIT, "+60 max hull, and it arrives full")
	_check(int(state.get(&"money")) == money_before - raise_price, "the raise costs its price")
	_check(not shop.buy_hull_raise() and player.max_hp == max_hull + Balance.HULL_UNIT, "one raise per shop")
	_check(shop.get_hull_raise_price() == raise_price + shop.config.hull_raise_price_step, "the next raise costs more")

	# Removal.
	var removal_card: CardData = hand.collection[0]
	var copies: int = hand.collection.count(removal_card)
	var size_before: int = hand.collection.size()
	_check(shop.remove_card(removal_card), "removing a card")
	_check(hand.collection.size() == size_before - 1 and hand.collection.count(removal_card) == copies - 1,
			"only one copy leaves the deck")
	_check(shop.removal_block_reason() != "" and not shop.remove_card(hand.collection[0]), "one removal per shop")
	shop.stock(4, 1)
	var expected: int = shop.config.removal_price + shop.config.removal_price_step + shop.config.price_per_floor * 4
	_check(shop.removal_block_reason() == "" and shop.get_removal_price() == expected,
			"the next shop allows another removal, and it costs more")
	while hand.collection.size() > shop.config.min_deck_size:
		hand.collection.pop_back()
	_check(shop.removal_block_reason().begins_with("Mazo mínimo"), "the deck never goes below the minimum")

	# Screen.
	state.call(&"add_loot", 1000, 0)
	paused = true
	var visit_done: Array[bool] = [false]
	var visit := func() -> void:
		await shop.visit(5, 1)
		visit_done[0] = true
	visit.call()
	await process_frame
	_check(screen.is_open and screen.visible, "visiting opens the shop screen")
	_check(screen.get_card_views().size() == shop.cards.size() and screen.get_item_tiles().size() == shop.items.size(),
			"one card view per card and one item tile per item")
	var money: int = int(state.get(&"money"))
	var cut: PackedStringArray = await _find_cut_descriptions()
	_check(cut.is_empty(), "every item description fits its shop tile: %s" % ", ".join(cut))
	screen.get_item_tiles()[0].pressed.emit()
	_check(shop.items_sold[0] and int(state.get(&"money")) < money, "clicking an item tile buys it")
	screen.get_card_views()[1].pressed.emit()
	_check(shop.cards_sold[1], "clicking a card buys it")
	hand.add_card_to_collection(shop.cards[1])
	screen.open_removal()
	await process_frame
	_check(screen.is_choosing_removal(), "the removal button opens the deck")
	screen.close_removal()
	(screen.get_node("%s" % _find_leave_path(screen)) as Button).pressed.emit()
	await process_frame
	_check(visit_done[0] and not screen.visible and not shop.is_open, "leaving closes the shop and ends the visit")
	paused = false

	run.queue_free()
	await process_frame
	RunMap.auto_pick = false
	print("Shop: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## Names of the items whose description does not fit a tile of the shop's size.
func _find_cut_descriptions() -> PackedStringArray:
	var window_size: Vector2i = root.size
	root.size = Vector2i(1280, 720)  # Headless opens a tiny window, where the font rounds up a lot.
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var holder := Control.new()
	holder.theme = NeonUi.hud_theme()
	layer.add_child(holder)
	var grid := GridContainer.new()
	grid.columns = 12
	holder.add_child(grid)
	for file: String in DirAccess.get_files_at("res://data/items"):
		var item: ItemData = load("res://data/items/" + file) as ItemData
		if item == null:
			continue
		var tile := ShopItemTile.new()
		tile.custom_minimum_size = ShopScreen.ITEM_TILE_SIZE
		grid.add_child(tile)
		tile.set_item(item)
	for i: int in 5:
		await process_frame
	var cut: PackedStringArray = PackedStringArray()
	for tile: ShopItemTile in grid.get_children():
		var label: Label = tile._description
		var needed: float = label.get_line_count() * label.get_line_height()
		if label.position.y + needed > (label.get_parent() as Control).size.y or label.get_parent().size.y > tile.size.y:
			cut.append(tile.item.display_name)
	layer.queue_free()
	root.size = window_size
	return cut


## Path of the "Seguir la ruta" button inside the screen.
func _find_leave_path(screen: ShopScreen) -> String:
	for node: Node in screen.find_children("*", "Button", true, false):
		if (node as Button).text.begins_with("Seguir"):
			return String(screen.get_path_to(node))
	return ""


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
