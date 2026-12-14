class_name FullEnergyStartEffect
extends ItemEffect
## Every floor starts with full card energy (Arranque en caliente).


func attach(inventory: ItemInventory) -> void:
	if inventory.card_hand != null:
		inventory.card_hand.start_with_full_energy = true
