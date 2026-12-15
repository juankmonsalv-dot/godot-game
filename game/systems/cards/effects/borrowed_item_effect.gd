class_name BorrowedItemEffect
extends CardEffect
## Lends the ship an item effect for a while: the same bullet modifiers and
## weapon scenes items use (Prisma divisor, Láser continuo, Misiles en órbita,
## Cadena eléctrica, Chip buscador), taken away again when the time runs out
## or the floor ends. The logic stays in ProjectileModifier and the weapon
## scenes; this only adds and removes them.

## Added to Player.projectile_modifiers while the effect lasts.
@export var projectile_modifiers: Array[ProjectileModifier] = []
## Instanced as children of the ship while the effect lasts (laser, drones).
@export var attachments: Array[PackedScene] = []
## Seconds. 0 or less lasts until the floor ends.
@export var duration: float = 6.0


func apply(target: Node, buffs: StatBuffs) -> void:
	var player: Player = target as Player
	if player == null:
		push_warning("BorrowedItemEffect: target is not a Player")
		return
	for modifier: ProjectileModifier in projectile_modifiers:
		if modifier == null:
			continue
		player.add_projectile_modifier(modifier)
		buffs.add_timed(_remove_modifier.bind(player.get_instance_id(), modifier), duration)
	for scene: PackedScene in attachments:
		if scene == null:
			continue
		var node: Node = scene.instantiate()
		player.add_child(node)
		buffs.add_timed(_free_node.bind(node.get_instance_id()), duration)


func get_duration() -> float:
	return duration if duration > 0.0 else -1.0


## Nodes are bound by instance id: they can be freed before the time runs out.
func _remove_modifier(player_id: int, modifier: ProjectileModifier) -> void:
	var player: Player = instance_from_id(player_id) as Player
	if player != null:
		player.remove_projectile_modifier(modifier)


func _free_node(node_id: int) -> void:
	var node: Node = instance_from_id(node_id) as Node
	if node != null:
		node.queue_free()
