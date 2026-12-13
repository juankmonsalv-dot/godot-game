class_name EnergyShieldEffect
extends ItemEffect
## Blocks whole hits. Recharges when each floor's wave starts.

@export var blocks_per_floor: int = 1
@export var color: Color = Color(0.35, 0.8, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return EnergyShieldNode.new()
