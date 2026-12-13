class_name FrenzyEffect
extends ItemEffect
## The less hull the ship has, the faster it shoots.

## Extra attack speed at 0 hull: 1.0 = +100 % (so +80 % at 1 of 5).
@export var max_bonus: float = 1.0
@export var color: Color = Color(1.0, 0.35, 0.3, 1.0)


func create_node() -> ItemEffectNode:
	return FrenzyNode.new()
