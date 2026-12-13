class_name EmpPulseEffect
extends ItemEffect
## When each floor's wave starts, regular enemies move slower for a while,
## including the ones that appear during that time.

## 0.7 = 30 % slower.
@export var speed_factor: float = 0.7
@export var duration: float = 5.0
@export var color: Color = Color(0.45, 0.75, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return EmpPulseNode.new()
