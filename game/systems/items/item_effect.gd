class_name ItemEffect
extends Resource
## Item logic that is more than a stat or bullet change (shields, card
## synergies, floor triggers). The .tres keeps the balance numbers; attach()
## creates an ItemEffectNode that holds the run state (charges, counters) and
## listens to the run through the ItemInventory (player, card_hand, spawner).
## The resource itself is shared and never changes during a run.


## Called once by ItemInventory.add_item() when the item is picked up.
func attach(inventory: ItemInventory) -> void:
	var node: ItemEffectNode = create_node()
	if node == null:
		return
	node.effect = self
	node.inventory = inventory
	inventory.add_child(node)


## Subclasses return the node that does the work. null = nothing to attach.
func create_node() -> ItemEffectNode:
	return null
