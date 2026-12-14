class_name FloorClearEnergyNode
extends ItemEffectNode
## Runtime of FloorClearEnergyEffect.


func _setup() -> void:
	if spawner != null:
		spawner.wave_cleared.connect(_on_wave_cleared)


func _on_wave_cleared(_wave: WaveData) -> void:
	if card_hand == null or player.is_dead:
		return
	var data: FloorClearEnergyEffect = effect as FloorClearEnergyEffect
	card_hand.bonus_energy_next_floor += data.energy
	show_popup("+%d de energía" % roundi(data.energy), data.color)
