class_name CritBlastEffect
extends ItemEffect
## Critical hits blow up around the target, at most once every `cooldown`
## seconds (Detonador crítico). Blasts are not critical, so they never chain.

@export var radius: float = 85.0
## Damage relative to the damage of the critical hit.
@export var damage_ratio: float = 0.6
@export var cooldown: float = 0.15
@export var color: Color = Color(1.0, 0.75, 0.2, 1.0)


func create_node() -> ItemEffectNode:
	return CritBlastNode.new()
