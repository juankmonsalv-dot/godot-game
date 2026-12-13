class_name KillEnergyNode
extends ItemEffectNode
## Runtime of KillEnergyEffect.

var rng := RandomNumberGenerator.new()


func _setup() -> void:
	rng.randomize()
	if spawner != null and card_hand != null:
		spawner.enemy_died.connect(_on_enemy_died)


func _on_enemy_died(_enemy_data: EnemyData, _position: Vector2, killed_by_player: bool) -> void:
	var data: KillEnergyEffect = effect as KillEnergyEffect
	if not killed_by_player or card_hand.energy >= card_hand.max_energy:
		return
	if rng.randf() >= data.chance:
		return
	card_hand.add_energy(data.energy)
	show_popup("+%s energía" % str(data.energy), data.color)
