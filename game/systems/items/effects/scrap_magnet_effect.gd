class_name ScrapMagnetEffect
extends ItemEffect
## Scrap dropped by enemies flies to the ship from anywhere in the arena.


func attach(inventory: ItemInventory) -> void:
	if inventory.scrap_field != null:
		inventory.scrap_field.magnet = true
