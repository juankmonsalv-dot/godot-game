class_name BossEffectNode
extends ItemEffectNode
## Runtime of BossEffect.


func _setup() -> void:
	if spawner == null:
		return
	spawner.boss_spawned.connect(_on_boss_spawned)
	spawner.boss_defeated.connect(_on_boss_defeated)
	if is_instance_valid(spawner.current_boss):
		_on_boss_spawned(spawner.current_boss)


func _on_boss_spawned(boss: Boss) -> void:
	boss.damage_taken_multiplier *= (effect as BossEffect).damage_multiplier


func _on_boss_defeated(_boss_data: BossData, _position: Vector2) -> void:
	var data: BossEffect = effect as BossEffect
	if player.is_dead:
		return
	if data.max_hp_on_defeat != 0:
		player.max_hp += data.max_hp_on_defeat
	if data.full_heal_on_defeat:
		player.heal(player.max_hp)
	if data.max_hp_on_defeat != 0 or data.full_heal_on_defeat:
		show_popup("¡Trofeo! +%d de vida máx." % data.max_hp_on_defeat, data.color)
