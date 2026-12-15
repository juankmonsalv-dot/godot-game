class_name Shop
extends Node
## The map's shop node: no combat, a screen where money buys punch cards for
## the deck, items by rarity, hull repairs and the removal of a deck card.
## Owns the stock and the rules; ShopScreen only shows them and asks.
## The run calls `await visit(floor_number, stage)`; the game stays paused
## until the player leaves.
## Money is GameState.money (read through /root/GameState so scripts run with -s).

signal opened()
signal closed()
## Something was bought. kind: &"card", &"item", &"repair" or &"removal".
signal purchased(kind: StringName, price: int)

@export var config: ShopConfig
@export var screen: ShopScreen
@export var player: Player
@export var card_hand: CardHand
@export var inventory: ItemInventory
@export var item_pool: ItemPool
## Cards for sale come from here (the reward pool).
@export var card_pool: CardPool
## Shows a toast for bought items (RunHud). CanvasLayer: RunHud needs GameState to compile.
@export var hud: CanvasLayer

var is_open: bool = false
var floor_number: int = 1
var cards: Array[CardData] = []
var cards_sold: Array[bool] = []
var items: Array[ItemData] = []
var items_sold: Array[bool] = []
## Repairs bought in this visit (each one costs more).
var repairs_done: int = 0
## Removals in this visit, and in the whole run (the price grows with the latter).
var removals_here: int = 0
var removals_total: int = 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	if config == null:
		config = ShopConfig.new()
	if screen != null:
		screen.bind(self)


## Opens the shop for `floor_number` and returns when the player leaves.
func visit(floor_number_now: int, stage: int) -> void:
	stock(floor_number_now, stage)
	is_open = true
	opened.emit()
	if screen != null:
		screen.open()
		await closed
	# Without a screen (tests) the caller decides when to call leave().


## Fills the shelves: cards from the card pool, one item per rarity slot.
func stock(floor_number_now: int, stage: int) -> void:
	floor_number = floor_number_now
	repairs_done = 0
	removals_here = 0
	cards.clear()
	items.clear()
	if card_pool != null:
		cards = card_pool.pick_random(config.card_count, rng)
	if item_pool != null:
		var owned: Array[StringName] = []
		if inventory != null:
			owned = inventory.get_owned_ids()
		var legendaries_left: int = 1
		for min_rarity: int in config.item_min_rarities:
			var picked: Array[ItemData] = item_pool.pick_random(1, rng, owned, min_rarity as ItemData.Rarity,
					stage, legendaries_left)
			if picked.is_empty():
				continue
			var item: ItemData = picked[0]
			owned.append(item.id)
			if item.rarity == ItemData.Rarity.LEGENDARY:
				legendaries_left = 0
			items.append(item)
		items.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.rarity < b.rarity)
	cards_sold.clear()
	cards_sold.resize(cards.size())
	cards_sold.fill(false)
	items_sold.clear()
	items_sold.resize(items.size())
	items_sold.fill(false)


func leave() -> void:
	if not is_open:
		return
	is_open = false
	if screen != null:
		screen.close()
	closed.emit()


func get_money() -> int:
	var state: Node = get_node_or_null(^"/root/GameState")
	return int(state.get(&"money")) if state != null else 0


func get_card_price(index: int) -> int:
	return config.get_card_price(cards[index], floor_number) if index >= 0 and index < cards.size() else 0


func get_item_price(index: int) -> int:
	return config.get_item_price(items[index], floor_number) if index >= 0 and index < items.size() else 0


func get_repair_price() -> int:
	return config.get_repair_price(repairs_done, floor_number)


func get_removal_price() -> int:
	return config.get_removal_price(removals_total, floor_number)


func get_deck() -> Array[CardData]:
	if card_hand == null:
		return [] as Array[CardData]
	return card_hand.collection


# --- Why something cannot be bought ("" = it can) -------------------------

func card_block_reason(index: int) -> String:
	if index < 0 or index >= cards.size():
		return "No existe"
	if cards_sold[index]:
		return "Vendida"
	return _money_reason(get_card_price(index))


func item_block_reason(index: int) -> String:
	if index < 0 or index >= items.size():
		return "No existe"
	if items_sold[index]:
		return "Vendido"
	return _money_reason(get_item_price(index))


func repair_block_reason() -> String:
	if player == null or player.hp >= player.max_hp:
		return "Casco al máximo"
	return _money_reason(get_repair_price())


func removal_block_reason() -> String:
	if removals_here >= config.removals_per_shop:
		return "Ya quitaste una carta aquí"
	if get_deck().size() <= config.min_deck_size:
		return "Mazo mínimo: %d cartas" % config.min_deck_size
	return _money_reason(get_removal_price())


# --- Purchases (false = refused, nothing changes) -------------------------

func buy_card(index: int) -> bool:
	if card_block_reason(index) != "" or card_hand == null:
		return false
	var price: int = get_card_price(index)
	_spend(price)
	cards_sold[index] = true
	card_hand.add_card_to_collection(cards[index])
	_after_purchase(&"card", price)
	return true


func buy_item(index: int) -> bool:
	if item_block_reason(index) != "" or inventory == null:
		return false
	var price: int = get_item_price(index)
	_spend(price)
	items_sold[index] = true
	var item: ItemData = items[index]
	inventory.add_item(item)
	if hud != null and hud.has_method(&"show_item_toast"):
		hud.call(&"show_item_toast", item)
	_after_purchase(&"item", price)
	return true


func buy_repair() -> bool:
	if repair_block_reason() != "":
		return false
	var price: int = get_repair_price()
	_spend(price)
	repairs_done += 1
	player.heal(config.repair_amount)
	_after_purchase(&"repair", price)
	return true


## Takes one copy of `card` out of the deck for the rest of the run.
func remove_card(card: CardData) -> bool:
	if removal_block_reason() != "" or card == null or not get_deck().has(card):
		return false
	var price: int = get_removal_price()
	_spend(price)
	removals_here += 1
	removals_total += 1
	card_hand.collection.erase(card)
	# The deck is rebuilt from the collection when the next floor starts;
	# keep the current piles in step too.
	if card_hand.deck != null:
		if card_hand.deck.draw_pile.has(card):
			card_hand.deck.draw_pile.erase(card)
		else:
			card_hand.deck.discard_pile.erase(card)
	_after_purchase(&"removal", price)
	return true


func _money_reason(price: int) -> String:
	return "" if get_money() >= price else "Te faltan %d $" % (price - get_money())


func _spend(price: int) -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state != null:
		state.call(&"add_loot", -price, 0)


func _after_purchase(kind: StringName, price: int) -> void:
	purchased.emit(kind, price)
	if screen != null:
		screen.refresh()
