class_name RepelBulletsEffect
extends CardEffect
## EMP blast around the ship: every enemy bullet within `radius` is pushed
## straight away from it (or, with `push` off, only slowed), keeping
## `speed_scale` of its speed. Instant.

@export var radius: float = 300.0
## Speed the pushed bullets keep (0.5 = half as fast, flying away).
@export_range(0.0, 2.0, 0.05) var speed_scale: float = 0.6
## true = bullets fly away from the ship; false = they keep coming, slowed.
@export var push: bool = true
@export var ring_color: Color = Color(0.45, 0.85, 1.0)


func apply(target: Node, _buffs: StatBuffs) -> void:
	var ship: Node2D = target as Node2D
	if ship == null or not ship.is_inside_tree():
		return
	var center: Vector2 = ship.global_position
	for node: Node in ship.get_tree().get_nodes_in_group(EnemyProjectilePool.GROUP):
		(node as EnemyProjectilePool).repel_in_radius(center, radius, speed_scale, push)
	Shockwave.blast(null, ship.get_parent(), center, radius, 0, false, ring_color)
