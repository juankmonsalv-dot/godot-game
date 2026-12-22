class_name ShieldBurstNode
extends ItemEffectNode
## Runtime of ShieldBurstEffect.


func _setup() -> void:
	player.shield_broken.connect(_on_shield_broken)


func _on_shield_broken() -> void:
	# Deferred: a hit can land in the middle of a physics query.
	_burst.call_deferred()


func _burst() -> void:
	if player == null or player.is_dead:
		return
	var data: ShieldBurstEffect = effect as ShieldBurstEffect
	var damage: int = roundi(player.damage * data.damage_ratio)
	Shockwave.blast(spawner, player.get_parent(), player.global_position, data.radius, damage, true, data.color)
	NeonFx.shake(0.3)
	show_popup("¡Descarga del escudo!", data.color)
