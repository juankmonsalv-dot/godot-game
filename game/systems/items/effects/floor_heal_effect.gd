class_name FloorHealEffect
extends ItemEffect
## Repairs the ship every time a floor's wave is cleared.

@export var amount: int = 60
## Repairs once every this many cleared waves.
@export_range(1, 20) var every_waves: int = 1
@export var color: Color = Color(0.4, 1.0, 0.5, 1.0)


func create_node() -> ItemEffectNode:
	return FloorHealNode.new()
