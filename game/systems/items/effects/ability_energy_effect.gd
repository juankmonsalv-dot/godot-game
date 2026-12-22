class_name AbilityEnergyEffect
extends ItemEffect
## Bobina de retorno: using the ship's ability gives card energy.

@export var energy: float = 1.0
@export var color: Color = Color(0.35, 0.95, 0.65)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		var ability: ShipAbilityController = get_ability()
		if ability != null and card_hand != null:
			ability.ability_used.connect(_on_ability_used)


	func _on_ability_used(_ability: ShipAbility) -> void:
		var data: AbilityEnergyEffect = effect as AbilityEnergyEffect
		card_hand.add_energy(data.energy)
		show_popup("+%s energía" % str(data.energy), data.color)
		play_item_sound(&"item_return_coil")
