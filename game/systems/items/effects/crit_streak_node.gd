class_name CritStreakNode
extends ItemEffectNode
## Runtime of CritStreakEffect: a bullet modifier that grows with each miss.

var _modifier := ProjectileModifier.new()


func _setup() -> void:
	player.add_projectile_modifier(_modifier)
	player.hit_dealt.connect(_on_hit_dealt)


## Critical chance gathered so far.
func get_bonus() -> float:
	return _modifier.crit_chance


func _on_hit_dealt(_target: Node2D, _at: Vector2, _amount: float, critical: bool) -> void:
	if critical:
		_modifier.crit_chance = 0.0
	else:
		_modifier.crit_chance = minf(1.0, _modifier.crit_chance + (effect as CritStreakEffect).chance_per_hit)


func _exit_tree() -> void:
	if is_instance_valid(player):
		player.remove_projectile_modifier(_modifier)
