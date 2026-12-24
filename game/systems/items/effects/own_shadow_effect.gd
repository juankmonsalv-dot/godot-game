class_name OwnShadowEffect
extends ItemEffect
## Sombra propia: a shadow repeats the ship's path one second later and shoots
## with it, at the same point, for part of the damage.

@export var delay: float = 1.0
@export_range(0.0, 1.0) var damage_ratio: float = 0.25
## With the laser (no bullets) it shoots this many times per second.
@export var laser_rate: float = 4.0
@export var color: Color = Color(0.62, 0.6, 0.85)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var shadow: Node2D
	var _path: Array[Transform2D] = []
	var _times := PackedFloat32Array()
	var _time: float = 0.0
	var _laser_wait: float = 0.0


	func _setup() -> void:
		player.shot_fired.connect(shoot)
		shadow = Node2D.new()
		var body: Node = player.get_node_or_null(^"Body")
		if body != null:
			var copy: Node2D = body.duplicate() as Node2D
			copy.visible = true
			shadow.add_child(copy)
		shadow.modulate = Color((effect as OwnShadowEffect).color, 0.6)
		shadow.top_level = true
		shadow.global_transform = player.global_transform
		player.get_parent().add_child.call_deferred(shadow)
		tree_exiting.connect(shadow.queue_free)


	func _physics_process(delta: float) -> void:
		shadow.visible = not player.is_dead
		if player.is_dead:
			return
		var data: OwnShadowEffect = effect as OwnShadowEffect
		_time += delta
		_path.append(player.global_transform)
		_times.append(_time)
		while _times[0] < _time - data.delay:
			_times.remove_at(0)
			shadow.global_transform = _path.pop_front()
		if player.bullet_weapon_enabled:
			return
		_laser_wait -= delta
		if _laser_wait <= 0.0 and not player.weapon_locked and Input.is_action_pressed(Player.ACTION_SHOOT):
			_laser_wait = 1.0 / data.laser_rate
			shoot()


	func shoot() -> void:
		var stats: ProjectileStats = player.get_projectile_stats()
		stats.damage = maxf(Balance.MIN_SPLIT_DAMAGE, stats.damage * (effect as OwnShadowEffect).damage_ratio)
		var aim: Vector2 = player.get_global_mouse_position()
		if player.aim_direction != Vector2.ZERO:
			aim = player.global_position + player.aim_direction.normalized() * 600.0
		var way: Vector2 = shadow.global_position.direction_to(aim)
		if way == Vector2.ZERO:
			way = Vector2.from_angle(player.global_rotation)
		var bullet: PlayerProjectile = PlayerProjectile.create()
		bullet.setup_with_stats(shadow.global_position + way * 20.0, way, stats)
		bullet.shooter = player
		bullet.modulate = (effect as OwnShadowEffect).color
		var parent: Node = player.projectile_parent if player.projectile_parent else player.get_parent()
		parent.add_child(bullet)
		Sfx.play_at(&"item_own_shadow", shadow.global_position)
