class_name OrbitBehavior
extends BulletBehavior
## "Anillo orbital": the bullet flies out to orbit_radius and then spirals away
## from the ship (orbit_growth) for orbit_lifetime, hitting the same enemy again every orbit_rehit_time.
## Synergy: planet_meteor (it is a planet, and falls on an enemy at the end).
## With the cap full, new bullets just fly straight.
## Numbers in BulletSynergies (Orbit group).

## Bullets circling right now (shared by every ship).
static var orbiting_count: int = 0


func get_kind() -> StringName:
	return &"orbit"


func get_role() -> Role:
	return Role.MOTION


func get_motion(bullet: PlayerProjectile, delta: float) -> Vector2:
	var ship: Node2D = bullet.shooter
	if not is_instance_valid(ship) or bullet.memo.has(&"orbit_free"):
		return bullet.velocity * delta
	var rules: BulletSynergies = BulletSynergies.get_rules()
	if not bullet.memo.has(&"orbit_angle"):
		var offset: Vector2 = bullet.global_position - ship.global_position
		if offset.length() < rules.orbit_radius:
			return bullet.velocity * delta
		if orbiting_count >= rules.orbit_max_bullets:
			bullet.memo[&"orbit_free"] = true
			return bullet.velocity * delta
		_join(bullet, offset, rules)
	var spin: float = bullet.memo[&"orbit_spin"]
	var radius: float = bullet.memo[&"orbit_distance"] + rules.orbit_growth * delta
	bullet.memo[&"orbit_distance"] = radius
	# Wider turns are slower in degrees, or the bullet would keep accelerating.
	var turn: float = deg_to_rad(rules.orbit_speed_degrees) * sqrt(rules.orbit_radius / radius)
	var angle: float = bullet.memo[&"orbit_angle"] + spin * turn * delta
	bullet.memo[&"orbit_angle"] = angle
	if bullet.age >= bullet.memo[&"orbit_rehit_at"]:
		bullet.memo[&"orbit_rehit_at"] = bullet.age + rules.orbit_rehit_time
		bullet.clear_hits()
	bullet.velocity = Vector2.from_angle(angle + spin * PI * 0.5) * bullet.velocity.length()
	if bullet.has_synergy(&"helix_orbit"):
		radius += sin(bullet.age * TAU * rules.helix_turns_per_second) * rules.helix_orbit_width \
				* float(bullet.memo.get(&"helix_side", 1.0))
	var target: Vector2 = ship.global_position + Vector2.from_angle(angle) * radius
	return target - bullet.global_position


func on_expire(bullet: PlayerProjectile) -> bool:
	# With orbit_mine the bullet stays as a mine instead of falling.
	if is_orbiting(bullet) and not bullet.parked and bullet.has_synergy(&"planet_meteor") \
			and not bullet.has_synergy(&"orbit_mine"):
		PlanetMeteor.open(bullet)
	return false


func draw(bullet: PlayerProjectile) -> void:
	if is_planet(bullet):
		PlanetMeteor.draw_planet(bullet, SnowballBehavior.DRAW_RADIUS)


func on_removed(bullet: PlayerProjectile) -> void:
	if bullet.memo.has(&"orbit_angle"):
		orbiting_count -= 1


## True while the bullet circles the ship.
static func is_orbiting(bullet: PlayerProjectile) -> bool:
	return bullet.memo.has(&"orbit_angle")


## True while it circles as a planet (planet_meteor).
static func is_planet(bullet: PlayerProjectile) -> bool:
	return is_orbiting(bullet) and not bullet.parked and bullet.has_synergy(&"planet_meteor")


func _join(bullet: PlayerProjectile, offset: Vector2, rules: BulletSynergies) -> void:
	orbiting_count += 1
	bullet.memo[&"orbit_angle"] = offset.angle()
	bullet.memo[&"orbit_distance"] = rules.orbit_radius
	# Keep turning the way the bullet was already drifting around the ship.
	bullet.memo[&"orbit_spin"] = -1.0 if offset.cross(bullet.velocity) < 0.0 else 1.0
	bullet.memo[&"orbit_rehit_at"] = bullet.age + rules.orbit_rehit_time
	bullet.set_lifetime(rules.orbit_lifetime)
	bullet.queue_redraw()
