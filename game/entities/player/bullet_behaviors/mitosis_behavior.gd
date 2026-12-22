class_name MitosisBehavior
extends BulletBehavior
## "Mitosis": halfway through its flight the bullet divides into several
## weaker ones. The copies keep every other behaviour (they orbit, come back,
## turn into mines...) but do not divide again.
## Numbers in BulletSynergies (Mitosis group).

const COLOR: Color = Color(0.7, 1.0, 0.35)


func get_kind() -> StringName:
	return &"mitosis"


func on_frame(bullet: PlayerProjectile, _delta: float) -> void:
	if bullet.parked or bullet.memo.has(&"divided"):
		return
	var rules: BulletSynergies = BulletSynergies.get_rules()
	if bullet.age < bullet.get_stats().lifetime * rules.mitosis_at_ratio:
		return
	bullet.memo[&"divided"] = true
	bullet.get_stats().damage *= rules.mitosis_damage_ratio
	var stats: ProjectileStats = bullet.get_stats().copy()
	if bullet.memo.has(&"snow_damage"):
		# The copies start growing again from the original size and damage.
		bullet.memo[&"snow_damage"] *= rules.mitosis_damage_ratio
		stats.size = bullet.memo[&"snow_size"]
		stats.damage = bullet.memo[&"snow_damage"]
	stats.lifetime *= 1.0 - rules.mitosis_at_ratio
	var others: Array[BulletBehavior] = []
	for behavior: BulletBehavior in stats.behaviors:
		if behavior != self:
			others.append(behavior)
	stats.behaviors = others
	BulletSynergies.resolve(stats)
	for i: int in rules.mitosis_copies:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var angle: float = deg_to_rad(rules.mitosis_angle_degrees) * (i / 2 + 1) * side
		var copy: PlayerProjectile = Player.PROJECTILE_SCENE.instantiate()
		copy.setup_with_stats(bullet.global_position, bullet.velocity.rotated(angle), stats)
		copy.shooter = bullet.shooter
		copy.modulate = COLOR
		bullet.get_parent().add_child.call_deferred(copy)
	bullet.modulate = COLOR
	NeonFx.hit(bullet.global_position, COLOR)
	NeonFx.ring(bullet.global_position, COLOR, 22.0)
	Sfx.play_at(&"bullet_split", bullet.global_position)
