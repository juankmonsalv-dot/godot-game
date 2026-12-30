class_name RadiationEffect
extends ItemEffect
## During every floor, all enemies (and the boss) slowly lose health.

## Seconds between ticks.
@export var interval: float = 2.0
@export var damage: int = 30
## False: regular enemies never drop below 1 health from radiation.
@export var lethal: bool = false
@export var color: Color = Color(0.55, 1.0, 0.3, 1.0)


func create_node() -> ItemEffectNode:
	return RadiationNode.new()
