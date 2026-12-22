class_name ShieldPowerNode
extends ItemEffectNode
## Runtime of ShieldPowerEffect: one bullet modifier, on only with a full shield.

var is_active: bool = false

var _modifier := ProjectileModifier.new()


func _setup() -> void:
	_modifier.damage_multiplier = (effect as ShieldPowerEffect).damage_multiplier
	player.shield_changed.connect(_refresh.unbind(2))
	player.hit_dealt.connect(_on_hit_dealt)
	_refresh()


func _refresh() -> void:
	var shield: PlayerShield = player.get_shield()
	var full: bool = shield != null and shield.is_full()
	if full == is_active:
		return
	is_active = full
	if full:
		player.add_projectile_modifier(_modifier)
	else:
		player.remove_projectile_modifier(_modifier)


func _on_hit_dealt(_target: Node2D, _at: Vector2, _amount: float, critical: bool) -> void:
	if critical and player.get_shield() != null:
		player.get_shield().hurry((effect as ShieldPowerEffect).crit_hurry)


func _exit_tree() -> void:
	if is_active and is_instance_valid(player):
		player.remove_projectile_modifier(_modifier)
