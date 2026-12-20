class_name Shockwave
extends Node2D
## Expanding ring that damages enemies (and the boss) around a point and can
## wipe enemy bullets. Item effects call Shockwave.blast(); the ring is only a
## visual that frees itself, the damage happens at once.

const GROW_TIME: float = 0.28
const LINE_WIDTH: float = 4.0
## Bosses are big: they are hit when their center is this much past the radius.
const BOSS_REACH: float = 60.0
## Blasts push harder than single bullets: knockback times this.
const BLAST_KNOCKBACK_SCALE: float = 1.5

var radius: float = 160.0
var color: Color = Color.WHITE
var _age: float = 0.0


## Hits every enemy within `radius` of `center` for `damage` and, with
## `clear_bullets`, removes the enemy bullets inside it. Returns enemies hit.
## The player's substats apply here, so every blast feels them: the radius
## grows with blast_radius_multiplier, hit enemies are pushed out with
## knockback, and the ones it kills may blow up too (chain_reaction_chance).
## `scale_radius` = false for a radius that already includes the multiplier.
static func blast(spawner: WaveSpawner, parent: Node, center: Vector2, blast_radius: float,
		damage: int, clear_bullets: bool, ring_color: Color, scale_radius: bool = true) -> int:
	var hits: int = 0
	var player: Player = _find_player(spawner if spawner != null else parent)
	if player != null and scale_radius:
		blast_radius *= player.blast_radius_multiplier
	var chained: Array[Vector2] = []
	if spawner != null:
		if clear_bullets and spawner.get_projectile_pool() != null:
			spawner.get_projectile_pool().clear_in_radius(center, blast_radius)
		if damage > 0 and spawner.is_running:
			var radius_squared: float = blast_radius * blast_radius
			for enemy: Enemy in spawner.get_active_enemies():
				if enemy.global_position.distance_squared_to(center) <= radius_squared:
					enemy.take_damage(damage)
					hits += 1
					if player == null:
						continue
					if not enemy.is_active:
						if randf() < player.chain_reaction_chance:
							chained.append(enemy.global_position)
					elif player.knockback > 0.0:
						var away: Vector2 = center.direction_to(enemy.global_position)
						enemy.push(away * player.knockback * BLAST_KNOCKBACK_SCALE)
			var boss: Boss = spawner.current_boss
			if is_instance_valid(boss) and boss.is_fighting \
					and boss.global_position.distance_to(center) <= blast_radius + BOSS_REACH:
				boss.apply_damage(damage)
				hits += 1
	if parent != null and parent.is_inside_tree():
		var ring := Shockwave.new()
		ring.radius = blast_radius
		ring.color = ring_color
		ring.z_index = 5
		parent.add_child(ring)
		ring.global_position = center
	for point: Vector2 in chained:
		# Deferred: the chain goes off one frame later, so it reads as a
		# reaction and cannot recurse inside this loop.
		var reaction: Callable = func() -> void:
			Shockwave._chain(spawner, parent, point, blast_radius, damage, ring_color)
		reaction.call_deferred()
	return hits


static func _chain(spawner: WaveSpawner, parent: Node, center: Vector2, blast_radius: float,
		damage: int, ring_color: Color) -> void:
	if spawner == null or not is_instance_valid(spawner) or not spawner.is_running:
		return
	if parent != null and not is_instance_valid(parent):
		parent = null
	blast(spawner, parent, center, blast_radius, damage, false, ring_color, false)


static func _find_player(node: Node) -> Player:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group(&"player") as Player


func _process(delta: float) -> void:
	_age += delta
	if _age >= GROW_TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _age / GROW_TIME
	var ring_color: Color = color
	ring_color.a = 1.0 - t
	draw_arc(Vector2.ZERO, radius * (0.35 + 0.65 * t), 0.0, TAU, 48, ring_color, LINE_WIDTH)
