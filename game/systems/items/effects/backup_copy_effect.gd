class_name BackupCopyEffect
extends ItemEffect
## Copia de seguridad: every few kills the last enemy comes back as a broken
## copy that fights for the ship. Dangerous enemies make stronger copies.

@export var kills: int = 10
@export var duration: float = 8.0
@export var max_copies: int = 3
@export var speed: float = 170.0
@export var shots_per_second: float = 1.6
## Damage per shot, in player bullets, plus this much per point of threat.
@export var damage_ratio: float = 0.6
@export var damage_per_threat: float = 0.2
@export var color: Color = Color(1.0, 0.17, 0.94)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var count: int = 0
	var copies: Array[Copy] = []


	func _setup() -> void:
		if spawner == null:
			return
		spawner.enemy_died.connect(_on_enemy_died)
		spawner.wave_cleared.connect(_remove_all.unbind(1))


	func _on_enemy_died(enemy_data: EnemyData, at: Vector2, killed_by_player: bool) -> void:
		if not killed_by_player:
			return
		count += 1
		var data: BackupCopyEffect = effect as BackupCopyEffect
		if count < data.kills:
			return
		count = 0
		copies = copies.filter(func(copy: Variant) -> bool: return is_instance_valid(copy) and not copy.is_queued_for_deletion())
		if copies.size() >= data.max_copies:
			copies.pop_front().queue_free()
		var copy := Copy.new()
		copy.data = data
		copy.spawner = spawner
		copy.player = player
		copy.threat = enemy_data.threat
		copy.art = _get_art(enemy_data)
		copy.position = at
		player.get_parent().add_child.call_deferred(copy)
		copies.append(copy)
		Sfx.play_at(&"item_backup_copy", at)


	func _get_art(enemy_data: EnemyData) -> PixelShipArt:
		var tone: Color = (effect as BackupCopyEffect).color
		var art: PixelShipArt = EnemySprites.get_art(enemy_data.id, &"", 1.0, tone)
		return art if art != null else PixelShipArt.get_art(ShipDesigns.for_enemy(enemy_data.id, enemy_data.look), enemy_data.radius, tone)


	func _remove_all() -> void:
		for copy: Variant in copies:
			if is_instance_valid(copy):
				copy.queue_free()
		copies.clear()


	func _exit_tree() -> void:
		_remove_all()


class Copy:
	extends Node2D

	const KEEP_DISTANCE: float = 190.0

	var data: BackupCopyEffect
	var spawner: WaveSpawner
	var player: Player
	var art: PixelShipArt
	var threat: int = 1
	var age: float = 0.0
	var _facing: float = 0.0
	var _shot_wait: float = 0.4

	func _physics_process(delta: float) -> void:
		age += delta
		if age >= data.duration:
			NeonFx.explosion(global_position, data.color, 14.0)
			queue_free()
			return
		queue_redraw()
		var target: Node2D = _find_target()
		if target == null:
			return
		var offset: Vector2 = target.global_position - global_position
		_facing = lerp_angle(_facing, offset.angle(), minf(1.0, delta * 8.0))
		var push: float = 1.0 if offset.length() > KEEP_DISTANCE else -0.4
		global_position += offset.normalized() * data.speed * push * delta
		_shot_wait -= delta
		if _shot_wait <= 0.0:
			_shot_wait = 1.0 / data.shots_per_second
			_shoot(offset.normalized())

	func _find_target() -> Node2D:
		var best: Node2D = null
		var best_distance: float = INF
		for enemy: Enemy in spawner.get_active_enemies():
			var distance: float = enemy.global_position.distance_squared_to(global_position)
			if distance < best_distance:
				best_distance = distance
				best = enemy
		if best == null and is_instance_valid(spawner.current_boss) and spawner.current_boss.is_fighting:
			best = spawner.current_boss
		return best

	func _shoot(way: Vector2) -> void:
		var stats := ProjectileStats.new()
		stats.damage = maxf(Balance.MIN_SPLIT_DAMAGE, player.damage * (data.damage_ratio + data.damage_per_threat * threat))
		stats.speed = 620.0
		stats.lifetime = 1.1
		var bullet: PlayerProjectile = PlayerProjectile.create()
		bullet.setup_with_stats(global_position + way * 18.0, way, stats)
		bullet.modulate = data.color
		get_parent().add_child(bullet)

	func _draw() -> void:
		if art == null:
			return
		# Broken picture: slices jump sideways now and then, and it blinks at the end.
		var glitch: float = 6.0 if fmod(age * 7.0, 1.0) < 0.25 else 0.0
		var alpha: float = 0.75 if data.duration - age > 1.5 or fmod(age, 0.2) < 0.1 else 0.25
		art.draw_at(self, Vector2(glitch, 0.0), _facing, Color(data.color, alpha * 0.5))
		art.draw_at(self, Vector2(-glitch, 0.0), _facing, Color(1.0, 0.75, 1.0, alpha))
		draw_rect(Rect2(-22.0, fmod(age * 60.0, 40.0) - 20.0, 44.0, 3.0), Color(data.color, 0.6 * alpha))
