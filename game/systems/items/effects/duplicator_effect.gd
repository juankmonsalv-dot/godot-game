class_name DuplicatorEffect
extends ItemEffect
## On pickup the player chooses one of their items and its effect counts
## twice (Duplicador). The run shows the choice: see ItemInventory.
## duplicate_requested. The only exception to "items are unique".

## How many of the player's items are offered to choose from.
@export var choices: int = 4


func attach(inventory: ItemInventory) -> void:
	inventory.request_duplicate(choices)
