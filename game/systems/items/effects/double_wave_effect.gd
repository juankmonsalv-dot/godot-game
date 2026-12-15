class_name DoubleWaveEffect
extends ItemEffect
## Oleada doble: on floors without a boss, once the field is cleared the same
## wave comes again. Floors that had their second wave pay more.

## Extra times the wave comes back (1 = a second wave).
@export_range(1, 5) var extra_waves: int = 1
## Floor reward (money and minerals) of a floor that repeated.
@export var reward_multiplier: float = 1.8
@export var color: Color = Color(0.3, 0.6, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return DoubleWaveNode.new()
