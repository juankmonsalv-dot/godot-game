class_name ShieldCardEffect
extends CardEffect
## Blocks the next whole hits of this floor (Escudo de emergencia). Uses the
## same damage filter idea and ring as the Escudo de energía item.

@export var blocks: int = 1
@export var color: Color = Color(0.35, 0.8, 1.0, 1.0)


func apply(target: Node, buffs: StatBuffs) -> void:
	var player: Player = target as Player
	if player == null:
		push_warning("ShieldCardEffect: target is not a Player")
		return
	var shield := CardShield.new()
	shield.charges = blocks
	shield.color = color
	player.add_child(shield)
	# Bound by id: the shield frees itself once it blocks.
	buffs.add_timed(_free_shield.bind(shield.get_instance_id()), -1.0)


## Until the floor ends (or the block is used, the node frees itself).
func get_duration() -> float:
	return -1.0


func _free_shield(shield_id: int) -> void:
	var shield: Node = instance_from_id(shield_id) as Node
	if shield != null:
		shield.queue_free()
