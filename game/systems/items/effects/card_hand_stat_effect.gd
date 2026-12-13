class_name CardHandStatEffect
extends ItemEffect
## Permanent change to a CardHand property (max_energy, seconds_per_energy...).
## Same math as StatModifier: current * percent + flat.

@export var modifier: StatModifier


func attach(inventory: ItemInventory) -> void:
	if inventory.card_hand == null or modifier == null:
		return
	modifier.apply(inventory.card_hand)
	# Refresh the HUD with the new maximum.
	inventory.card_hand.add_energy(0.0)
