class_name CardTempoEffect
extends ItemEffect
## Every card played gives a short ship buff that stacks (Núcleo sobrecargado).

@export var stat: StringName = &"attack_speed"
## 0.3 = +30 % of the ship's unbuffed value per card.
@export var percent: float = 0.3
@export var flat: float = 0.0
@export var duration: float = 3.0
@export var color: Color = Color(1.0, 0.7, 0.2, 1.0)


func create_node() -> ItemEffectNode:
	return CardTempoNode.new()
