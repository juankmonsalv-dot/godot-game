class_name ScrapFieldStatEffect
extends ItemEffect
## Permanent change to a ScrapField property (pickup_radius...).
## Same math as StatModifier: current * percent + flat.

@export var modifier: StatModifier


func attach(inventory: ItemInventory) -> void:
	if inventory.scrap_field != null and modifier != null:
		modifier.apply(inventory.scrap_field)
