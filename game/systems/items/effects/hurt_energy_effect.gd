class_name HurtEnergyEffect
extends ItemEffect
## Caja negra: every hit that costs hull gives card energy.

@export var energy: float = 1.0
@export var color: Color = Color(1.0, 0.55, 0.2)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var _last_hp: int = 0


	func _setup() -> void:
		_last_hp = player.hp
		player.hp_changed.connect(_on_hp_changed)


	func _on_hp_changed(hp: int, _max_hp: int) -> void:
		var lost: bool = hp < _last_hp
		_last_hp = hp
		if not lost or hp <= 0 or card_hand == null:
			return
		var data: HurtEnergyEffect = effect as HurtEnergyEffect
		card_hand.add_energy(data.energy)
		show_popup("+%s energía" % str(data.energy), data.color)
		play_item_sound(&"item_flight_recorder")
