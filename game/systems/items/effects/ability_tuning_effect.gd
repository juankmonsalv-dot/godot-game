class_name AbilityTuningEffect
extends ItemEffect
## Changes how the ship's own ability recharges (Refrigerante, Reactor gemelo).

@export var cooldown_multiplier: float = 1.0
@export var extra_charges: int = 0


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		var data: AbilityTuningEffect = effect as AbilityTuningEffect
		var ability: ShipAbilityController = get_ability()
		if ability == null:
			return
		ability.cooldown_multiplier *= data.cooldown_multiplier
		ability.max_charges += data.extra_charges
		if data.extra_charges > 0:
			ability.ability_ready.connect(func(_used: ShipAbility) -> void: play_item_sound(&"item_twin_reactor"))
