class_name ScrapCounterEffect
extends ItemEffect
## Every `pieces_per_trigger` scrap pieces picked up give energy and/or repair
## the hull (Fundición, Blindaje de chatarra). The count carries across floors.

@export var pieces_per_trigger: int = 5
@export var energy: float = 0.0
@export var heal: int = 0
@export var color: Color = Color(1.0, 0.82, 0.25, 1.0)


func create_node() -> ItemEffectNode:
	return ScrapCounterNode.new()
