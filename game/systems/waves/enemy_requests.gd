class_name EnemyRequests
extends RefCounted
## What enemies and bosses ask WaveSpawner for while in play: leeches split
## when the player kills them, carriers and mine layers drop enemies, healers
## heal (or shield) the enemies around them and bosses call minions. Every
## enemy it adds goes through the spawner, so it counts towards the same wave.

## Most rocks enemies can leave at once, and the free space they keep around the ship.
const MAX_ROCKS: int = 12
const ROCK_CLEARANCE: float = 36.0

var _spawner: WaveSpawner
var _rocks: AsteroidField
var _rng: RandomNumberGenerator


func _init(spawner: WaveSpawner, rng: RandomNumberGenerator) -> void:
	_spawner = spawner
	_rng = rng


## Drops `split_count` children evenly around the death point.
func spawn_split(parent: EnemyData, center: Vector2) -> void:
	_spawn_ring(parent.split_into, parent.split_count, center, parent.radius)


## Carriers and mine layers: deferred, the enemy asks during a physics step.
## `source` is the enemy that asks (bound by the spawner); its drops remember it.
func on_spawn_requested(enemy_data: EnemyData, count: int, center: Vector2, source: Enemy = null) -> void:
	if enemy_data != null and count > 0:
		_spawn_from_enemy.call_deferred(enemy_data, count, center, source)


## Dish antennas: the other enemies of the same theme within `radius` fire faster for a while
## (other boosters do not, so antennas never chain).
func on_boost_requested(source: Enemy, center: Vector2, radius: float, factor: float, seconds: float) -> void:
	var radius_squared: float = radius * radius
	for child: Node in _spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy != source and enemy.is_active and enemy.data.theme == source.data.theme \
				and not enemy.data.boosts_allies() \
				and enemy.global_position.distance_squared_to(center) <= radius_squared:
			enemy.boost_fire(factor, seconds)


## Node stations: the enemies `parent` dropped shut down with it (deaths, not kills: no scrap).
func shut_down_children(parent: Enemy) -> void:
	for child: Node in _spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active and enemy.spawn_parent == parent:
			enemy.destroy()


func on_heal_requested(source: Enemy, center: Vector2, radius: float, amount: int) -> void:
	var radius_squared: float = radius * radius
	for child: Node in _spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy != source and enemy.is_active \
				and enemy.global_position.distance_squared_to(center) <= radius_squared:
			if source.data.heal_as_phase_seconds > 0.0:
				enemy.grant_ghost(source.data.heal_as_phase_seconds)
			elif source.data.heal_as_shield:
				enemy.grant_shield(amount, source.data.shield_grant_cap)
				if source.data.escort_shield_bound:
					enemy.bind_shield_to(source)
			else:
				enemy.heal(amount)


## Dreadnoughts: their turrets ride on them (deferred, like the other requests).
func on_mounts_requested(host: Enemy) -> void:
	_spawn_mounts.call_deferred(host)


## Powder kegs: deferred, so a chain of kegs never nests inside a hit. Kills count as the player's.
func on_blast_requested(source: EnemyData, center: Vector2) -> void:
	_blast.call_deferred(source, center)


## Clouds, burning circles and walls (deferred: walls add a physics body).
func on_zone_requested(source: Enemy, center: Vector2, angle: float) -> void:
	var zone := EnemyZone.new()
	zone.setup(source, source.data.zone_kind if source.data.zone_interval > 0.0 else EnemyZone.Kind.CLOUD, _spawner._target)
	_add_zone.call_deferred(zone, center, angle)


## Salvagers: the wreck returns with part of its health, once.
func on_revive_requested(source: Enemy, wreck: Dictionary) -> void:
	_revive.call_deferred(wreck, source.data.revive_health)


func on_alarm_raised(source: Enemy) -> void:
	for enemy: Enemy in _spawner.get_active_enemies():
		if enemy != source:
			enemy._tactics.alert()


## What EnemyTricks asks for (deferred: bodies and enemies are added outside the physics step).
func on_trick_requested(source: Enemy, kind: StringName, info: Dictionary) -> void:
	_do_trick.call_deferred(source, source.data, source.life_id, kind, info)


func _do_trick(source: Enemy, data: EnemyData, life: int, kind: StringName, info: Dictionary) -> void:
	if not _spawner.is_running:
		return
	var is_same: bool = source.is_active and source.life_id == life
	match kind:
		&"rock":
			_add_rock(data, info["position"], info["radius"])
		&"charge":
			_hurt_around(info["position"], data.charge_radius, data.charge_enemy_damage)
		&"scrap":
			for field: Node in _spawner.get_tree().get_nodes_in_group(ScrapField.GROUP):
				(field as ScrapField).drop(info["position"], info["count"])
		&"launch":
			if is_same:
				var aim: Vector2 = info["aim"]
				var start: Vector2 = source.global_position + aim * (source._radius + data.launch_enemy.radius)
				var acrobat: Enemy = _spawner._spawn_enemy(data.launch_enemy, _spawner._clamp_to_bounds(start))
				acrobat._heading = aim
		&"veil":
			if is_same:
				var veil := EnemyVeil.new()
				veil.setup(source, _spawner)
				_spawner.add_child(veil)
		&"echo":
			# Only while a relay still stands: its death lets them go.
			if is_same:
				var enemy: Enemy = _spawner._spawn_enemy(info["data"], info["position"], info["affix"])
				enemy.health = maxi(1, ceili(float(enemy.max_health) * EnemyTricks.ECHO_HEALTH))
				enemy._tricks.is_echo = true
				Sfx.play_variant_at(&"enemy_skill", &"echo", enemy.global_position)
				NeonFx.ring(enemy.global_position, enemy.accent_color, enemy._radius * 2.5)


## Rocks of haulers and heralds share one field. None lands on the ship: it would trap it.
func _add_rock(data: EnemyData, center: Vector2, radius: float) -> void:
	var target: Node2D = _spawner.get_target()
	if target != null and target.global_position.distance_to(center) < radius + ROCK_CLEARANCE:
		return
	if AsteroidField.touches_any(center, radius):
		return
	if not is_instance_valid(_rocks):
		_rocks = AsteroidField.new()
		_spawner.add_child(_rocks)
	_rocks.add_rock(center, radius, _rng, MAX_ROCKS)
	Sfx.play_variant_at(&"enemy_skill", data.id, center)


## End of a wave: no zones, no wrecks for the next one.
func clear_field() -> void:
	EnemyTactics.wrecks.clear()
	EnemyTricks.fallen.clear()
	if is_instance_valid(_rocks):
		_rocks.clear()
	for child: Node in _spawner.get_children():
		if child is EnemyZone or child is EnemyVeil:
			child.queue_free()


func _blast(source: EnemyData, center: Vector2) -> void:
	if not _spawner.is_running:
		return
	_hurt_around(center, source.blast_radius, source.blast_enemy_damage)


func _hurt_around(center: Vector2, radius: float, amount: int) -> void:
	var damage: float = float(amount) * Balance.ENEMY_HEALTH_TUNING \
			* _spawner.current_wave.enemy_health_multiplier * DifficultyModifiers.enemy_health
	for enemy: Enemy in _spawner.get_active_enemies():
		var reach: float = radius + enemy._radius
		if enemy.is_active and enemy.global_position.distance_squared_to(center) <= reach * reach:
			enemy.take_damage(damage)


func _add_zone(zone: EnemyZone, center: Vector2, angle: float) -> void:
	if not _spawner.is_running:
		zone.free()
		return
	_spawner.add_child(zone)
	zone.global_position = center
	zone.rotation = angle


func _revive(wreck: Dictionary, health_share: float) -> void:
	if not _spawner.is_running:
		return
	var enemy: Enemy = _spawner._spawn_enemy(wreck["data"], wreck["position"], wreck["affix"])
	enemy.health = maxi(1, ceili(float(enemy.max_health) * health_share))
	enemy._tactics.is_revived = true
	NeonFx.ring(enemy.global_position, enemy.accent_color, enemy._radius * 2.5)


func on_minions_requested(enemy_data: EnemyData, count: int, center: Vector2) -> void:
	if enemy_data != null and count > 0:
		# Deferred: the boss may ask in the middle of a physics step.
		_spawn_minions.call_deferred(enemy_data, count, center)


func _spawn_from_enemy(enemy_data: EnemyData, count: int, center: Vector2, source: Enemy = null) -> void:
	if not _spawner.is_running:
		return
	# The parent may have died (and been reused) before this deferred call.
	var parent: Enemy = source if source != null and source.is_active else null
	if count == 1:
		_spawner._spawn_enemy(enemy_data, _spawner._clamp_to_bounds(center)).spawn_parent = parent
	else:
		for enemy: Enemy in _spawn_ring(enemy_data, count, center, enemy_data.radius * 2.5):
			enemy.spawn_parent = parent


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
func _spawn_ring(enemy_data: EnemyData, count: int, center: Vector2, radius: float) -> Array[Enemy]:
	var spawned: Array[Enemy] = []
	var start_angle: float = _rng.randf() * TAU
	for i: int in count:
		var offset: Vector2 = Vector2.from_angle(start_angle + TAU * float(i) / float(count)) * radius
		spawned.append(_spawner._spawn_enemy(enemy_data, _spawner._clamp_to_bounds(center + offset)))
	return spawned
