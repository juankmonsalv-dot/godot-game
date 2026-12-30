class_name ShopConfig
extends Resource
## Prices and stock of the map's shop node. Balance lives in data/shop/shop_config.tres.
## Every price grows by `price_per_floor` × floor number.

@export_group("Cards")
## Punch cards for sale (picked from the reward pool, weighted by rarity).
@export_range(0, 6) var card_count: int = 3
## Price by card rarity (COMMON, UNCOMMON, RARE).
@export var card_prices: PackedInt32Array = PackedInt32Array([45, 70, 110])

@export_group("Items")
## One item per entry, of at least that rarity (FILLER, UPGRADE, KEY, LEGENDARY).
## The default stocks a cheap item, an upgrade and a key item.
@export var item_min_rarities: PackedInt32Array = PackedInt32Array([0, 1, 2])
## Price by item rarity (FILLER, UPGRADE, KEY, LEGENDARY).
@export var item_prices: PackedInt32Array = PackedInt32Array([30, 60, 120, 220])

@export_group("Services")
## Hull points restored by one repair.
@export_range(60, 600) var repair_amount: int = 60
@export var repair_price: int = 12
## Each repair in the same shop costs this much more.
@export var repair_price_step: int = 4
## Max hull points one raise adds (they arrive full).
@export_range(60, 600) var hull_raise_amount: int = 60
@export var hull_raise_price: int = 60
## Each raise in the run costs this much more (in every later shop too).
@export var hull_raise_price_step: int = 30
@export_range(0, 5) var hull_raises_per_shop: int = 1
## Removing a card from the deck.
@export var removal_price: int = 50
## Each removal in the run costs this much more (in every later shop too).
@export var removal_price_step: int = 25
@export_range(0, 5) var removals_per_shop: int = 1
## The deck never goes below this many cards (the hand has 3 slots).
@export_range(1, 10) var min_deck_size: int = 3

@export_group("Scaling")
@export var price_per_floor: int = 2


func get_card_price(card: CardData, floor_number: int) -> int:
	if card == null or card_prices.is_empty():
		return 0
	return card_prices[clampi(card.rarity, 0, card_prices.size() - 1)] + price_per_floor * floor_number


func get_item_price(item: ItemData, floor_number: int) -> int:
	if item == null or item_prices.is_empty():
		return 0
	return item_prices[clampi(item.rarity, 0, item_prices.size() - 1)] + price_per_floor * floor_number


func get_repair_price(repairs_done: int, floor_number: int) -> int:
	return repair_price + repair_price_step * repairs_done + price_per_floor * floor_number / 2


func get_hull_raise_price(raises_done: int, floor_number: int) -> int:
	return hull_raise_price + hull_raise_price_step * raises_done + price_per_floor * floor_number


func get_removal_price(removals_done: int, floor_number: int) -> int:
	return removal_price + removal_price_step * removals_done + price_per_floor * floor_number
