class_name CritEnergyEffect
extends ItemEffect
## Critical hits give card energy back, at most once every `cooldown` seconds
## (Sifón crítico).

@export var energy: float = 0.2
@export var cooldown: float = 0.4
@export var color: Color = Color(1.0, 0.85, 0.3, 1.0)


func create_node() -> ItemEffectNode:
	return CritEnergyNode.new()
