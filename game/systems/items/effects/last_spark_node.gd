class_name LastSparkNode
extends ItemEffectNode
## Runtime of LastSparkEffect. It sits at the end of the damage filters and
## the shield at the front, so a shield is always spent before the spark.

var is_used: bool = false


func _setup() -> void:
	player.damage_filters.append(_filter_damage)


func _filter_damage(amount: int) -> int:
	if is_used or amount < player.hp:
		return amount
	is_used = true
	show_popup("¡Última chispa!", (effect as LastSparkEffect).color)
	return maxi(0, player.hp - Balance.HULL_UNIT)


func _exit_tree() -> void:
	if is_instance_valid(player):
		player.damage_filters.erase(_filter_damage)
