class_name StatModifier
extends Resource
## A permanent change to one player stat (items use it).
## Final change = current value * percent + flat, rounded for whole-number stats
## (hull and shield in blocks, see Balance.round_hull).
## Items are picked between floors, when no card buffs are active, so the
## percent applies to the ship's real value.

## Property name on the player node: max_hp, move_speed, damage, attack_speed,
## projectile_speed, projectile_lifetime...
@export var stat: StringName = &"attack_speed"
@export var flat: float = 0.0
## 0.2 means +20 % of the current value.
@export var percent: float = 0.0


func apply(target: Node) -> void:
	if target == null or not (stat in target):
		push_warning("StatModifier: target has no property '%s'" % stat)
		return
	var current: Variant = target.get(stat)
	var delta: float = float(current) * percent + flat
	if stat == &"max_hp" or stat == &"max_shield":
		target.set(stat, int(current) + Balance.round_hull(delta))
	elif current is int:
		target.set(stat, int(current) + roundi(delta))
	else:
		target.set(stat, float(current) + delta)
