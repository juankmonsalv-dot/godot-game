class_name LastSparkEffect
extends ItemEffect
## Once per run, a hit that would destroy the ship leaves it at 1 HP instead.

@export var color: Color = Color(1.0, 0.85, 0.3, 1.0)


func create_node() -> ItemEffectNode:
	return LastSparkNode.new()
