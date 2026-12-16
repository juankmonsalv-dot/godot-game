class_name BoomerangBehavior
extends BulletBehavior
## "Bumerán": the bullet slows down on the way out, turns around and flies back
## to the ship, hitting again what it already hit. The ship catches it.
## Synergies: boomerang_orbit (caught bullets start orbiting) and
## boomerang_mine (drops a mine where it turns).
## Numbers in BulletSynergies (Boomerang group).

const PHASE_OUT: int = 0
const PHASE_BACK: int = 1


func get_kind() -> StringName:
	return &"boomerang"


func get_role() -> Role:
	return Role.MOTION


func on_fired(bullet: PlayerProjectile) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	bullet.memo[&"boomerang_turn_at"] = bullet.get_stats().lifetime * rules.boomerang_turn_ratio


func get_motion(bullet: PlayerProjectile, delta: float) -> Vector2:
	var ship: Node2D = bullet.shooter
	if not is_instance_valid(ship):
		return bullet.velocity * delta
	var rules: BulletSynergies = BulletSynergies.get_rules()
	if bullet.phase == PHASE_OUT:
		var turn_at: float = bullet.memo[&"boomerang_turn_at"]
		if bullet.age < turn_at:
			var slow: float = lerpf(1.0, rules.boomerang_min_speed_ratio, bullet.age / turn_at)
			return bullet.velocity * (delta * slow)
		_turn(bullet, rules)
	var to_ship: Vector2 = ship.global_position - bullet.global_position
	if to_ship.length() <= rules.boomerang_catch_radius:
		_catch(bullet)
		return bullet.velocity * delta if not bullet.is_queued_for_deletion() else Vector2.ZERO
	var speed: float = bullet.get_stats().speed * rules.boomerang_return_speed_ratio
	var rate: float = deg_to_rad(rules.boomerang_return_turn_degrees) * delta
	var turn: float = clampf(angle_difference(bullet.velocity.angle(), to_ship.angle()), -rate, rate)
	bullet.velocity = Vector2.from_angle(bullet.velocity.angle() + turn) * speed
	return bullet.velocity * delta


func _turn(bullet: PlayerProjectile, rules: BulletSynergies) -> void:
	bullet.phase = PHASE_BACK
	bullet.clear_hits()
	bullet.set_lifetime(rules.boomerang_return_lifetime)
	if bullet.has_synergy(&"boomerang_mine"):
		MineBehavior.drop_mine(bullet)


func _catch(bullet: PlayerProjectile) -> void:
	var orbit: BulletBehavior = bullet.find_behavior(&"orbit")
	if orbit != null and bullet.has_synergy(&"boomerang_orbit"):
		# Fly on through the ship and out to the orbit.
		bullet.phase = 0
		bullet.clear_hits()
		bullet.set_motion(orbit)
		return
	bullet.queue_free()
