class_name EnemyWeapons
extends RefCounted
## How an Enemy shoots: windup and cooldown, aimed bursts, rings, sweeping
## beams, death bursts and hazards that hurt the target along a segment
## (beams, fences, trails). State lives on the Enemy (`e`).

## The enemy that shoots.
var e: Enemy


func _init(enemy: Enemy) -> void:
	e = enemy


func update_fire(delta: float) -> void:
	if e._projectiles == null:
		return
	var in_range: bool = e.global_position.distance_squared_to(e._target.global_position) <= e.data.fire_range * e.data.fire_range
	if not in_range:
		# Out of range: wait, and show the full windup again once back in range.
		e._fire_cooldown = maxf(e._fire_cooldown, e.data.fire_windup)
		set_charging(false)
		return
	e._fire_cooldown -= delta * e._fire_boost
	var charging: bool = e._fire_cooldown <= e.data.fire_windup
	if charging and not e._is_charging:
		# Lined shots lock now and fire after the rest of the windup.
		e._aim = aim_direction(maxf(e._fire_cooldown, 0.0) if e.data.aim_line else 0.0)
	set_charging(charging)
	if e._fire_cooldown <= 0.0:
		fire()
		e._fire_cooldown += e._fire_interval
		e._tricks.on_fired()
		set_charging(false)


func fire() -> void:
	var data: EnemyData = e.data
	if data.cloak_alpha > 0.0:
		e._reveal_left = Enemy.CLOAK_REVEAL_TIME
	if data.rune_radius > 0.0:
		place_rune()
	if data.boosts_allies():
		# The beam reached the target: the machines around speed up.
		Sfx.play_variant_at(&"enemy_shot", data.id, e.global_position)
		e._boost_flash = Enemy.BOOST_FLASH_TIME
		e.boost_requested.emit(e, e.global_position, data.boost_radius, data.boost_fire_rate, data.boost_seconds)
		e.queue_redraw()
		return
	if data.launch_enemy != null:
		Sfx.play_variant_at(&"enemy_skill", data.id, e.global_position)
		e.trick_requested.emit(e, &"launch", {"aim": e._aim})
		return
	if data.has_beam():
		e._beam_left = data.beam_duration
		Sfx.play_variant_at(&"enemy_beam", data.id, e.global_position)
		e._beam_angle = e._aim.angle()
		# Sweeps towards where the target went while the line was showing.
		var to_target: Vector2 = e.global_position.direction_to(e._target.global_position)
		e._beam_sign = 1.0 if e._aim.angle_to(to_target) >= 0.0 else -1.0
		e.rotation = e._beam_angle
		e.queue_redraw()
		return
	var count: int = data.burst_count + e._tactics.scrap_level
	Sfx.play_variant_at(&"enemy_shot", data.id, e.global_position)
	if data.ring_pattern:
		for i: int in count:
			shoot(Vector2.from_angle(e._spin_angle + TAU * float(i) / float(count)), data.projectile_speed)
		e._spin_angle = wrapf(e._spin_angle + deg_to_rad(data.spin_degrees_per_shot), 0.0, TAU)
		return
	var aim: Vector2 = e._aim if data.aim_line else aim_direction(0.0)
	if data.burst_line_spacing > 0.0:
		# A wall of parallel bullets: dodge through a gap (mantas).
		var side: Vector2 = aim.orthogonal() * data.burst_line_spacing
		for i: int in count:
			shoot(aim, data.projectile_speed, side * (float(i) - float(count - 1) * 0.5))
		return
	e._tactics.on_fired(aim)
	var spread: float = deg_to_rad(data.burst_spread_degrees)
	if e._tactics.scrap_level > 0:
		spread = deg_to_rad(EnemyTactics.SCRAP_FAN_DEGREES) * float(count - 1)
	for i: int in count:
		var t: float = 0.0 if count == 1 else float(i) / float(count - 1) - 0.5
		shoot(aim.rotated(t * spread), data.projectile_speed)


## Towards the target or, for predictive enemies, towards where the target will
## be when a bullet fired `delay` seconds from now reaches it (straight-line guess).
func aim_direction(delay: float) -> Vector2:
	var target_position: Vector2 = e._target.global_position
	if not e._predictive or not (e._target is CharacterBody2D):
		return e.global_position.direction_to(target_position)
	var target_velocity: Vector2 = (e._target as CharacterBody2D).velocity
	var bullet_speed: float = e.data.projectile_speed * e._projectile_speed_scale * e._projectiles.speed_factor
	var start: Vector2 = target_position + target_velocity * delay
	var flight: float = intercept_time(start - e.global_position, target_velocity, bullet_speed)
	return e.global_position.direction_to(start + target_velocity * flight)


## Time for a bullet at `speed` from the origin to meet a point at `offset`
## moving at `velocity`. Without a solution (target outruns the bullet), the
## time to reach where it is now. Capped so far shots do not aim wildly.
static func intercept_time(offset: Vector2, velocity: Vector2, speed: float) -> float:
	const MAX_LEAD_TIME: float = 1.5
	if speed <= 0.0:
		return 0.0
	var fallback: float = minf(offset.length() / speed, MAX_LEAD_TIME)
	var a: float = velocity.length_squared() - speed * speed
	var b: float = 2.0 * offset.dot(velocity)
	var c: float = offset.length_squared()
	var t: float = -1.0
	if absf(a) < 0.001:
		if b < 0.0:
			t = -c / b
	else:
		var disc: float = b * b - 4.0 * a * c
		if disc >= 0.0:
			var root: float = sqrt(disc)
			var t1: float = (-b - root) / (2.0 * a)
			var t2: float = (-b + root) / (2.0 * a)
			if t1 > 0.0 and t2 > 0.0:
				t = minf(t1, t2)
			elif t1 > 0.0 or t2 > 0.0:
				t = maxf(t1, t2)
	if t <= 0.0:
		return fallback
	return minf(t, MAX_LEAD_TIME)


## Monoliths: a rune circle under the target that blows up after rune_delay.
func place_rune() -> void:
	if e._runes.size() >= e.data.rune_max:
		return
	Sfx.play_variant_at(&"enemy_shot", e.data.id, e.global_position)
	e._runes.append(e._target.global_position)
	e._rune_times.append(e.data.rune_delay)
	e.queue_redraw()


## The bullet it fired, or null without a pool.
func shoot(direction: Vector2, speed: float, offset: Vector2 = Vector2.ZERO) -> EnemyProjectile:
	if e._projectiles == null:
		return null
	speed *= e._projectile_speed_scale
	var bullet: EnemyProjectile = e._projectiles.fire(e.global_position + offset + direction * e._radius, direction, speed,
			e.get_scaled_damage(e.data.projectile_damage), e.data.projectile_lifetime, e.shot_color,
			e.data.projectile_pierces_rocks, e.data.id)
	if bullet != null:  # Items can stop every enemy shot.
		bullet.bounces_left = e.data.projectile_bounces
	return bullet


## Sweepers: stand still while the laser turns, then go back to strafing.
func update_beam(delta: float) -> void:
	e._beam_left -= delta
	e._beam_angle += deg_to_rad(e.data.beam_sweep_degrees) * e._beam_sign * delta
	e.rotation = e._beam_angle
	var direction: Vector2 = Vector2.from_angle(e._beam_angle)
	var start: Vector2 = e.global_position + direction * e._radius
	hurt_if_near_segment(start, e.global_position + direction * e.data.beam_length,
			e.data.beam_width * 0.5, e.data.projectile_damage)
	if e.data.beam_both_ends:
		hurt_if_near_segment(e.global_position - direction * e._radius, e.global_position - direction * e.data.beam_length,
				e.data.beam_width * 0.5, e.data.projectile_damage)
	e.queue_redraw()
	if e._beam_left <= 0.0:
		e._beam_left = 0.0
		e._fire_cooldown = e._fire_interval


## Beams, fences and trails: hurts the target if it is within `half_width`
## of the segment a-b (with its own radius), at most every HAZARD_HIT_COOLDOWN.
func hurt_if_near_segment(a: Vector2, b: Vector2, half_width: float, amount: int) -> bool:
	if e._hazard_cooldown > 0.0 or amount <= 0:
		return false
	var point: Vector2 = e._target.global_position
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, a, b)
	var reach: float = half_width + Enemy.TARGET_RADIUS
	if point.distance_squared_to(closest) > reach * reach:
		return false
	if e._target.has_method(&"take_damage"):
		HitSource.mark(e.data.id)
		e._target.call(&"take_damage", e.get_scaled_damage(amount))
	e._hazard_cooldown = Enemy.HAZARD_HIT_COOLDOWN
	return true


## Bullets in a ring around it (death bursts, kamikaze explosions).
func release_burst(count: int) -> void:
	release_ring(count, e.data.death_burst_speed)


## `count` bullets evenly in every direction at `speed` (bursts, impact waves).
func release_ring(count: int, speed: float) -> void:
	if count <= 0 or e._projectiles == null:
		return
	var start: float = randf() * TAU
	for i: int in count:
		shoot(Vector2.from_angle(start + TAU * float(i) / float(count)), speed)


func set_charging(value: bool) -> void:
	if e._is_charging != value:
		e._is_charging = value
		e.queue_redraw()
