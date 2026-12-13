class_name FearEffect
extends ItemEffect
## The first squad of each floor appears weakened.

## 0.5 = half health (rounded up, at least 1).
@export var health_factor: float = 0.5


func create_node() -> ItemEffectNode:
	return FearNode.new()
