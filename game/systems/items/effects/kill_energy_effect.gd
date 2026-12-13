class_name KillEnergyEffect
extends ItemEffect
## Enemies destroyed by the player sometimes give card energy back.

@export_range(0.0, 1.0) var chance: float = 0.12
@export var energy: float = 1.0
@export var color: Color = Color(0.3, 0.9, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return KillEnergyNode.new()
