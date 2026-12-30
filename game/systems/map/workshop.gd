class_name Workshop
extends Resource
## Rules of the map's workshop node: the player repairs the hull,
## raises its maximum, upgrades one card of the deck or tunes a stat for the
## rest of the run (WorkshopUpgrade). Numbers are data: data/map/workshop.tres.
## Knows nothing of the screen (WorkshopScreen) or the run.

## Hull repaired, as a fraction of max hull (rounded up, at least 1).
@export_range(0.0, 1.0) var repair_fraction: float = 0.5
## Max hull the raise gives; the new points arrive full.
@export_range(60, 600) var hull_raise: int = 180
## An upgraded card gets this many more uses per draw.
@export_range(0, 5) var extra_uses: int = 1
## Its cooldown between uses is multiplied by this.
@export_range(0.0, 1.0) var cooldown_multiplier: float = 0.75
## Added to the upgraded card's name.
@export var name_suffix: String = "+"
## How many different services can be paid in one visit.
@export_range(1, 20) var services_per_visit: int = 2
## Stat services, in the order the screen shows them.
@export var upgrades: Array[WorkshopUpgrade] = []

@export_group("Prices")
## Always below the shop's (data/shop/shop_config.tres): the raise costs much
## more than the repair, so picking between them is a real choice.
@export var repair_price: int = 10
@export var hull_raise_price: int = 45
@export var upgrade_price: int = 30
## Each price grows by this × floor number (the repair, by half), like the shop.
@export var price_per_floor: int = 2

const UPGRADED_META: StringName = &"workshop_upgraded"


func get_repair_price(floor_number: int) -> int:
	return repair_price + price_per_floor * floor_number / 2


func get_hull_raise_price(floor_number: int) -> int:
	return hull_raise_price + price_per_floor * floor_number


func get_upgrade_price(floor_number: int) -> int:
	return upgrade_price + price_per_floor * floor_number


func get_stat_price(upgrade: WorkshopUpgrade, floor_number: int) -> int:
	return upgrade.price + price_per_floor * floor_number


## The stat service with this id, null if there is none.
func find_upgrade(id: StringName) -> WorkshopUpgrade:
	for upgrade: WorkshopUpgrade in upgrades:
		if upgrade.id == id:
			return upgrade
	return null


## Hull the repair gives a ship with `max_hp` (before capping at max).
func get_repair_amount(max_hp: int) -> int:
	return maxi(Balance.HULL_UNIT, Balance.ceil_hull(float(max_hp) * repair_fraction))


## Heals the player. Returns the hull actually restored.
func repair(player: Player) -> int:
	if player == null:
		return 0
	var before: int = player.hp
	player.heal(get_repair_amount(player.max_hp))
	return player.hp - before


## Raises the max hull for the rest of the run. Returns the points added.
func raise_hull(player: Player) -> int:
	if player == null:
		return 0
	var before: int = player.max_hp
	player.raise_max_hull(hull_raise)
	return player.max_hp - before


## A card is upgraded once.
static func is_upgraded(card: CardData) -> bool:
	return card != null and card.has_meta(UPGRADED_META)


func can_upgrade(card: CardData) -> bool:
	return card != null and not is_upgraded(card) and card.uses + extra_uses <= 9


## The improved copy of `card` (the original resource is shared, never changed).
func make_upgrade(card: CardData) -> CardData:
	var upgraded: CardData = card.duplicate() as CardData
	upgraded.uses = mini(9, card.uses + extra_uses)
	upgraded.cooldown = card.cooldown * cooldown_multiplier
	upgraded.display_name = card.display_name + name_suffix
	upgraded.set_meta(UPGRADED_META, true)
	return upgraded


## What the upgrade changes, in Spanish, e.g. "+1 uso · recarga −25 %".
func describe_upgrade() -> String:
	var parts: PackedStringArray = PackedStringArray()
	if extra_uses > 0:
		parts.append("+%d %s" % [extra_uses, "uso" if extra_uses == 1 else "usos"])
	if cooldown_multiplier < 1.0:
		parts.append("recarga −%d %%" % roundi((1.0 - cooldown_multiplier) * 100.0))
	return " · ".join(parts)


## The cards of the collection that can be upgraded, without repeats.
func get_upgradable(collection: Array[CardData]) -> Array[CardData]:
	var result: Array[CardData] = []
	for card: CardData in collection:
		if can_upgrade(card) and not result.has(card):
			result.append(card)
	return result


## Swaps one copy of `card` in the hand's collection for its upgrade. The
## deck is rebuilt from the collection when the next floor starts.
## Returns the upgraded card, or null if `card` is not in the collection.
func upgrade_in(card_hand: CardHand, card: CardData) -> CardData:
	if card_hand == null or not can_upgrade(card):
		return null
	var index: int = card_hand.collection.find(card)
	if index < 0:
		return null
	var upgraded: CardData = make_upgrade(card)
	card_hand.collection[index] = upgraded
	return upgraded
