class_name FloorLaunchEffect
extends ItemEffect
## Catapulta de salida: speed and attack speed for the first seconds of a floor.

@export var duration: float = 6.0
@export var move_bonus: float = 0.3
@export var attack_bonus: float = 0.2


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		if spawner != null and card_hand != null:
			spawner.wave_started.connect(_on_wave_started)


	func _on_wave_started(_wave: WaveData) -> void:
		var data: FloorLaunchEffect = effect as FloorLaunchEffect
		var buffs: StatBuffs = card_hand.get_buffs()
		buffs.add_buff(player, &"move_speed", 0.0, data.move_bonus, data.duration)
		buffs.add_buff(player, &"attack_speed", 0.0, data.attack_bonus, data.duration)
		play_item_sound(&"item_launch_catapult")
