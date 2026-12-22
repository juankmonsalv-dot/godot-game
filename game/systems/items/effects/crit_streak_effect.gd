class_name CritStreakEffect
extends ItemEffect
## Every hit that is not critical raises the critical chance until one is
## (Racha fría).

@export var chance_per_hit: float = 0.04


func create_node() -> ItemEffectNode:
	return CritStreakNode.new()
