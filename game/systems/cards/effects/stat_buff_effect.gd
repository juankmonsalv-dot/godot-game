class_name StatBuffEffect
extends CardEffect
## Raises a player stat for a while. Final change = base * percent + flat.

## Property name on the player node: attack_speed, damage, move_speed,
## acceleration, projectile_speed, projectile_lifetime (range), projectile_size.
@export var stat: StringName = &"attack_speed"
@export var flat: float = 0.0
## 0.3 means +30 % of the stat without other card buffs (buffs add up, not multiply).
@export var percent: float = 0.0
## Seconds. 0 or less lasts until the floor ends.
@export var duration: float = 5.0


func apply(target: Node, buffs: StatBuffs) -> void:
	buffs.add_buff(target, stat, flat, percent, duration)


func get_duration() -> float:
	return duration if duration > 0.0 else -1.0
