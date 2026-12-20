class_name EnemyRequests
extends RefCounted
## What enemies and bosses ask WaveSpawner for while in play: leeches split
## when the player kills them, carriers and mine layers drop enemies, healers
## heal (or shield) the enemies around them and bosses call minions. Every
## enemy it adds goes through the spawner, so it counts towards the same wave.

var _spawner: WaveSpawner
var _rng: RandomNumberGenerator


func _init(spawner: WaveSpawner, rng: RandomNumberGenerator) -> void:
	_spawner = spawner
	_rng = rng


## Drops `split_count` children evenly around the death point.
func spawn_split(parent: EnemyData, center: Vector2) -> void:
	_spawn_ring(parent.split_into, parent.split_count, center, parent.radius)


## Carriers and mine layers: deferred, the enemy asks during a physics step.
func on_spawn_requested(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if enemy_data != null and count > 0:
		_spawn_from_enemy.call_deferred(enemy_data, count, center)


func on_heal_requested(source: Enemy, center: Vector2, radius: float, amount: int) -> void:
	var radius_squared: float = radius * radius
	for child: Node in _spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy != source and enemy.is_active \
				and enemy.global_position.distance_squared_to(center) <= radius_squared:
			if source.data.heal_as_shield:
				enemy.grant_shield(amount, source.data.shield_grant_cap)
			else:
				enemy.heal(amount)


## Dreadnoughts: their turrets ride on them (deferred, like the other requests).
func on_mounts_requested(host: Enemy) -> void:
	_spawn_mounts.call_deferred(host)


func on_minions_requested(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if enemy_data != null and count > 0:
		# Deferred: the boss may ask in the middle of a physics step.
		_spawn_minions.call_deferred(enemy_data, count, center)


func _spawn_from_enemy(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if not _spawner.is_running:
		return
	if count == 1:
		_spawner._spawn_enemy(enemy_data, _spawner._clamp_to_bounds(center))
	else:
		_spawn_ring(enemy_data, count, center, enemy_data.radius * 2.5)


func _spawn_mounts(host: Enemy) -> void:
	if not _spawner.is_running or not host.is_active or not host.data.has_mounts():
		return
	var data: EnemyData = host.data
	var scale: float = host._radius / maxf(data.radius, 0.001)
	for offset: Vector2 in EnemyMounts.offsets(data, scale):
		var rider: Enemy = _spawner._spawn_enemy(data.mount_enemy, host.global_position + offset.rotated(host.rotation))
		rider.mount_on(host, offset)


func _spawn_minions(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if _spawner.is_running and _spawner.current_boss != null:
		_spawn_ring(enemy_data, count, center, enemy_data.radius * 2.0)


## `count` enemies evenly spaced on a circle of `radius` around `center`.
func _spawn_ring(enemy_data: EnemyData, count: int, center: Vector2, radius: float) -> void:
	var start_angle: float = _rng.randf() * TAU
	for i: int in count:
		var offset: Vector2 = Vector2.from_angle(start_angle + TAU * float(i) / float(count)) * radius
		_spawner._spawn_enemy(enemy_data, _spawner._clamp_to_bounds(center + offset))
