class_name CompoundInterestEffect
extends ItemEffect
## When each floor's wave starts, gives a share of the money the player holds.

## 0.1 = 10 % of the current money, rounded down.
@export var rate: float = 0.1
@export var color: Color = Color(1.0, 0.85, 0.3, 1.0)


func create_node() -> ItemEffectNode:
	return CompoundInterestNode.new()
