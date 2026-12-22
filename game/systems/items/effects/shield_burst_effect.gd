class_name ShieldBurstEffect
extends ItemEffect
## When a hit takes the last shield point, a shockwave hurts the enemies around
## and erases enemy bullets (Escudo reactivo).

@export var radius: float = 190.0
## Damage relative to the ship's bullet damage.
@export var damage_ratio: float = 4.0
@export var color: Color = Color(0.35, 0.8, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return ShieldBurstNode.new()
