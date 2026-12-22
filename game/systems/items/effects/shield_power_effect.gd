class_name ShieldPowerEffect
extends ItemEffect
## While the shield is full your shots hit harder, and every critical hit
## brings the recharge closer (Bastión).

@export var damage_multiplier: float = 1.3
## Seconds taken off the shield's wait by each critical hit.
@export var crit_hurry: float = 0.5
@export var color: Color = Color(1.0, 0.8, 0.25, 1.0)


func create_node() -> ItemEffectNode:
	return ShieldPowerNode.new()
