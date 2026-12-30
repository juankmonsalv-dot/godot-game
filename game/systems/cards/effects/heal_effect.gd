class_name HealEffect
extends CardEffect
## Repairs the ship hull by calling heal(amount) on the player.

@export var amount: int = 60


func apply(target: Node, _buffs: StatBuffs) -> void:
	if target.has_method(&"heal"):
		target.call(&"heal", amount)
	else:
		push_warning("HealEffect: target has no heal(amount: int) method")
