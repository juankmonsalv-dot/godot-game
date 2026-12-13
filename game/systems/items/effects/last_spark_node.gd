class_name LastSparkNode
extends ItemEffectNode
## Runtime of LastSparkEffect. Goes after the other damage filters (it is
## added last), so a shield is spent before the spark.

var is_used: bool = false


func _setup() -> void:
	player.damage_filters.append(_filter_damage)


func _filter_damage(amount: int) -> int:
	if is_used or amount < player.hp:
		return amount
	is_used = true
	show_popup("¡Última chispa!", (effect as LastSparkEffect).color)
	return player.hp - 1


func _exit_tree() -> void:
	if is_instance_valid(player):
		player.damage_filters.erase(_filter_damage)
