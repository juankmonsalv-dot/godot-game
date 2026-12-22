class_name FloorHealNode
extends ItemEffectNode
## Runtime of FloorHealEffect.

var _waves: int = 0


func _setup() -> void:
	if spawner != null:
		spawner.wave_cleared.connect(_on_wave_cleared)


func _on_wave_cleared(_wave: WaveData) -> void:
	var data: FloorHealEffect = effect as FloorHealEffect
	_waves += 1
	if _waves % maxi(1, data.every_waves) != 0:
		return
	if player.is_dead or player.hp >= player.max_hp:
		return
	player.heal(data.amount)
	show_popup("+%d" % data.amount, data.color)
