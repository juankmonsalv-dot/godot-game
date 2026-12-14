class_name BossEffect
extends ItemEffect
## Items about bosses: more damage against them (Matagigantes) and a prize
## when one falls (Trofeo).

## Multiplies every hit on a boss (1.5 = +50 %).
@export var damage_multiplier: float = 1.0
## When a boss is defeated: max hull gained and whether the hull is fully repaired.
@export var max_hp_on_defeat: int = 0
@export var full_heal_on_defeat: bool = false
@export var color: Color = Color(1.0, 0.6, 0.2, 1.0)


func create_node() -> ItemEffectNode:
	return BossEffectNode.new()
