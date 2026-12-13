class_name FloorHealNode
extends ItemEffectNode
## Runtime of FloorHealEffect.


func _setup() -> void:
	if spawner != null:
		spawner.wave_cleared.connect(_on_wave_cleared)


func _on_wave_cleared(_wave: WaveData) -> void:
	var data: FloorHealEffect = effect as FloorHealEffect
	if player.is_dead or player.hp >= player.max_hp:
		return
	player.heal(data.amount)
	show_popup("+%d" % data.amount, data.color)
