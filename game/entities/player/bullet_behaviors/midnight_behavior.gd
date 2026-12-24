class_name MidnightBehavior
extends BulletBehavior
## "Las doce en punto": the bullet flies a little and hangs in the air until
## the bell rings (MidnightBellEffect calls release_all). Then it flies to the
## cursor, and any other motion (orbit, boomerang...) starts from there.
## A waiting bullet still hits what touches it.
## Numbers in BulletSynergies (Midnight group).

const WAITING: StringName = &"midnight"

## Bullets waiting for the bell.
static var held: Array[PlayerProjectile] = []


func get_kind() -> StringName:
	return &"midnight"


func get_role() -> Role:
	return Role.MOTION


func on_fired(bullet: PlayerProjectile) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	# Too many: the oldest leave their place.
	if held.size() >= rules.midnight_max_bullets:
		held[0].retire()
		held.remove_at(0)
	bullet.memo[WAITING] = true
	bullet.set_lifetime(rules.midnight_wait_limit)
	held.append(bullet)


func get_motion(bullet: PlayerProjectile, delta: float) -> Vector2:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	return bullet.velocity * delta * maxf(0.0, 1.0 - bullet.age / rules.midnight_brake_time)


func on_removed(bullet: PlayerProjectile) -> void:
	held.erase(bullet)


## Sends every waiting bullet to `target`. Returns how many.
static func release_all(target: Vector2, damage_multiplier: float) -> int:
	var count: int = 0
	for bullet: PlayerProjectile in held:
		if not is_instance_valid(bullet) or bullet.is_retired():
			continue
		count += 1
		var stats: ProjectileStats = bullet.get_stats()
		stats.damage *= damage_multiplier
		if bullet.memo.has(&"snow_damage"):
			bullet.memo[&"snow_damage"] *= damage_multiplier
		var way: Vector2 = bullet.global_position.direction_to(target)
		bullet.velocity = (way if way != Vector2.ZERO else bullet.velocity.normalized()) * stats.speed
		bullet.rotation = bullet.velocity.angle()
		bullet.memo.erase(WAITING)
		# The rest of its behaviours see a bullet that was just fired.
		bullet.age = 0.0
		bullet.set_lifetime(stats.lifetime)
		bullet.set_motion(_next_motion(stats))
		bullet.clear_hits()
	held.clear()
	return count


static func _next_motion(stats: ProjectileStats) -> BulletBehavior:
	for kind: StringName in BulletSynergies.MOTION_PRIORITY:
		var behavior: BulletBehavior = stats.find_behavior(kind)
		if behavior != null and kind != &"midnight":
			return behavior
	return null
