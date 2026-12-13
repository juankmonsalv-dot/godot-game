class_name LootBonusEffect
extends ItemEffect
## Changes what the run pays: floor rewards, scrap value and boss items.
## Multipliers stack by multiplying (two ×2 = ×4).

## Money of each floor reward.
@export var money_multiplier: float = 1.0
## Minerals of each floor reward.
@export var minerals_multiplier: float = 1.0
## Money of each scrap piece picked up.
@export var scrap_value_multiplier: float = 1.0
## Free random items after beating a boss.
@export var boss_bonus_items: int = 0


func attach(inventory: ItemInventory) -> void:
	inventory.money_multiplier *= money_multiplier
	inventory.minerals_multiplier *= minerals_multiplier
	inventory.boss_bonus_items += boss_bonus_items
	if inventory.scrap_field != null:
		inventory.scrap_field.value_multiplier *= scrap_value_multiplier
