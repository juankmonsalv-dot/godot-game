class_name FloorClearEnergyEffect
extends ItemEffect
## Clearing a floor's wave gives card energy for the next floor.

@export var energy: float = 1.0
@export var color: Color = Color(0.4, 0.85, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return FloorClearEnergyNode.new()
