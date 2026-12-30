class_name VolatileEffect
extends ItemEffect
## Enemies the player destroys explode and hurt the ones around them
## (Balas volátiles). Explosion kills explode too: chains are part of the fun.

@export var damage: int = 30
@export var radius: float = 90.0
@export var color: Color = Color(1.0, 0.55, 0.2, 1.0)


func create_node() -> ItemEffectNode:
	return VolatileNode.new()
