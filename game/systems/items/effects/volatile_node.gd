class_name VolatileNode
extends ItemEffectNode
## Runtime of VolatileEffect.


func _setup() -> void:
	if spawner != null:
		spawner.enemy_died.connect(_on_enemy_died)


func _on_enemy_died(_enemy_data: EnemyData, death_position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		# Deferred: the death may come from inside another hit or blast.
		_explode.call_deferred(death_position)


func _explode(center: Vector2) -> void:
	if spawner == null or not spawner.is_running:
		return
	var data: VolatileEffect = effect as VolatileEffect
	Shockwave.blast(spawner, spawner.get_parent(), center, data.radius, data.damage, false, data.color)
