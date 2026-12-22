class_name ShieldMirrorEffect
extends ItemEffect
## Every shield point spent fires homing bullets all around (Escudo espejo).

@export var bullets: int = 8
## Damage of each bullet relative to the ship's bullet damage.
@export var damage_ratio: float = 1.0
@export var homing_degrees: float = 360.0
@export var color: Color = Color(0.8, 0.9, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return ShieldMirrorNode.new()
