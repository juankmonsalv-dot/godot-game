class_name LastEnemyScrapEffect
extends ItemEffect
## Campana final: the last enemy of each wave drops extra scrap, whoever kills it.

@export var pieces: int = 5


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var _rung: bool = false


	func _setup() -> void:
		if spawner == null or inventory.scrap_field == null:
			return
		spawner.wave_started.connect(_reset.unbind(1))
		spawner.wave_repeated.connect(_reset.unbind(2))
		spawner.enemy_died.connect(_on_enemy_died)


	func _reset() -> void:
		_rung = false


	func _on_enemy_died(_enemy_data: EnemyData, at: Vector2, _killed_by_player: bool) -> void:
		# Once per wave: events that bring their own enemies empty the field often.
		if _rung or not spawner.is_timeline_done() or spawner.alive_count > 0:
			return
		_rung = true
		inventory.scrap_field.drop(at, (effect as LastEnemyScrapEffect).pieces)
		play_item_sound(&"item_last_bell")
