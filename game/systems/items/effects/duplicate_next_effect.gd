class_name DuplicateNextEffect
extends ItemEffect
## Gemelo oscuro: the next item picked up counts twice (ItemInventory.duplicate_item).
## Items that duplicate others (Duplicador) are skipped and the wait goes on.

@export var color: Color = Color(0.85, 0.3, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return DuplicateNextNode.new()
