class_name FrenzyNode
extends ItemEffectNode
## Runtime of FrenzyEffect. Keeps exactly how much attack speed it added (like
## StatBuffs), so cards and other items can change attack_speed too.

## Attack speed this effect is adding right now.
var bonus: float = 0.0


func _setup() -> void:
	player.hp_changed.connect(_on_hp_changed)
	_on_hp_changed(player.hp, player.max_hp)


func _on_hp_changed(hp: int, max_hp: int) -> void:
	var base: float = player.attack_speed - bonus
	var missing: float = 1.0 - float(hp) / float(maxi(1, max_hp))
	var new_bonus: float = base * (effect as FrenzyEffect).max_bonus * clampf(missing, 0.0, 1.0)
	player.attack_speed = base + new_bonus
	bonus = new_bonus


func _exit_tree() -> void:
	if is_instance_valid(player):
		player.attack_speed -= bonus
	bonus = 0.0
