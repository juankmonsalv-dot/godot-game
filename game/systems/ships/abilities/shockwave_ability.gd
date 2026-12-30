class_name ShockwaveAbility
extends ShipAbility
## Tanque: a ring around the ship that hits every enemy inside and wipes the
## enemy bullets in it (Shockwave.blast).

@export var radius: float = 230.0
## Already in the ×3 scale (Balance.DAMAGE_UNIT).
@export var damage: int = 120
@export var clears_bullets: bool = true


func activate(controller: ShipAbilityController) -> bool:
	var player: Player = controller.player
	if player == null:
		return false
	if clears_bullets:
		# Bullets go even when no spawner is known (sandboxes).
		for node: Node in player.get_tree().get_nodes_in_group(EnemyProjectilePool.GROUP):
			(node as EnemyProjectilePool).clear_in_radius(player.global_position, radius)
	Shockwave.blast(controller.spawner, player.get_parent(), player.global_position, radius,
			damage, false, color)
	return true
