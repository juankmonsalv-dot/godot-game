class_name EventReward
extends Resource
## What an event adds to the floor reward when it succeeds. The run applies it
## after the wave: loot multiplier and extra loot on the reward screen, bonus
## items in the item offer and bonus cards straight into the collection.
## A failed event gives nothing (the floor's normal reward still comes).

## Multiplies the floor's money and minerals (portal = 2 or more).
@export_range(0.0, 10.0) var loot_multiplier: float = 1.0
## Added after the multiplier.
@export var money: int = 0
@export var minerals: int = 0
## Extra items in the item offer, at least this rarity when possible.
@export_range(0, 5) var bonus_items: int = 0
@export var bonus_item_min_rarity: ItemData.Rarity = ItemData.Rarity.FILLER
## Random cards from the reward pool added to the collection.
@export_range(0, 5) var bonus_cards: int = 0


func is_empty() -> bool:
	return loot_multiplier == 1.0 and money == 0 and minerals == 0 \
			and bonus_items == 0 and bonus_cards == 0


## Adds another reward on top of this one (multipliers multiply).
func merge(other: EventReward) -> void:
	if other == null:
		return
	loot_multiplier *= other.loot_multiplier
	money += other.money
	minerals += other.minerals
	bonus_items += other.bonus_items
	bonus_item_min_rarity = maxi(bonus_item_min_rarity, other.bonus_item_min_rarity) as ItemData.Rarity
	bonus_cards += other.bonus_cards
