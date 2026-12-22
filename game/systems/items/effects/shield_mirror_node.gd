class_name ShieldMirrorNode
extends ItemEffectNode
## Runtime of ShieldMirrorEffect.

var _last_points: int = 0


func _setup() -> void:
	_last_points = player.get_shield().points if player.get_shield() != null else 0
	player.shield_changed.connect(_on_shield_changed)


func _on_shield_changed(points: int, _max_shield: int) -> void:
	if points < _last_points:
		_reflect.call_deferred()
	_last_points = points


func _reflect() -> void:
	if player == null or player.is_dead:
		return
	var data: ShieldMirrorEffect = effect as ShieldMirrorEffect
	var stats := ProjectileStats.new()
	stats.source = player
	stats.damage = maxf(Balance.MIN_SPLIT_DAMAGE, player.damage * data.damage_ratio)
	stats.speed = player.projectile_speed
	stats.lifetime = player.projectile_lifetime
	stats.crit_chance = player.crit_chance
	stats.crit_multiplier = player.crit_multiplier
	stats.homing_turn_rate = data.homing_degrees
	var parent: Node = player.projectile_parent if player.projectile_parent else player.get_parent()
	for i: int in data.bullets:
		var direction: Vector2 = Vector2.from_angle(TAU * i / data.bullets)
		var bullet: PlayerProjectile = Player.PROJECTILE_SCENE.instantiate()
		bullet.setup_with_stats(player.global_position + direction * PlayerShield.RADIUS, direction, stats)
		bullet.shooter = player
		bullet.modulate = data.color
		parent.add_child(bullet)
	Sfx.play(&"ricochet")
