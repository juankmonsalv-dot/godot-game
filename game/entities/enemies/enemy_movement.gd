class_name EnemyMovement
extends RefCounted
## How an Enemy moves: one function per behavior (chase, orbit, ranged
## strafing, dash, blink, trace, kamikaze), steering helpers and the pull of
## black holes. State lives on the Enemy (`e`); this only holds the logic.

## The enemy this moves.
var e: Enemy


func _init(enemy: Enemy) -> void:
	e = enemy


## Runs the behavior of the enemy's data (or the kamikaze dive) for one frame.
func update(delta: float) -> void:
	if e.affix != null and e.affix.kamikaze:
		kamikaze_dive(delta)
		return
	if e._tactics.move(delta) or e._tricks.move(delta):
		return
	match e.data.behavior:
		EnemyData.Behavior.CHASE:
			chase(delta)
		EnemyData.Behavior.ORBIT:
			orbit(delta)
			if e.data.orbit_fires:
				e._weapons.update_fire(delta)
		EnemyData.Behavior.RANGED:
			if e._beam_left > 0.0:
				e._weapons.update_beam(delta)
			else:
				hold_range(delta)
				e._weapons.update_fire(delta)
		EnemyData.Behavior.DASH:
			dash(delta)
		EnemyData.Behavior.BLINK:
			blink(delta)
		EnemyData.Behavior.TRACE:
			trace(delta)
		EnemyData.Behavior.BROADSIDE:
			e._tactics.sail(delta)
		EnemyData.Behavior.BOUNCE:
			e._tactics.bounce(delta)


## Moves its own gravity well, or feels the pull (and crush) of black holes.
## Returns false if the horizon destroyed it.
func update_gravity(delta: float) -> bool:
	if e._well_id >= 0:
		GravityField.update_well(e._well_id, e.global_position,
				e.data.pull_strength if e.data.pulls() else e.data.bullet_pull_strength)
	elif GravityField.well_count > 0 and not (e.affix != null and e.affix.nature_immune):
		e.global_position += GravityField.pull_at(e.global_position, false, true) * (delta * Enemy.TIDAL_PULL_SCALE)
		if GravityField.is_swallowed(e.global_position):
			# The horizon crushes instead of deleting: tough enemies survive
			# a brush with it, weak ones do not.
			e._tidal_damage += float(e.max_health) * Enemy.TIDAL_DAMAGE_FRACTION * delta
			var whole: int = int(e._tidal_damage)
			if whole > 0:
				e._tidal_damage -= float(whole)
				e.health -= whole
				e.modulate = Enemy.HIT_FLASH_COLOR
				e._hit_flash = Enemy.HIT_FLASH_TIME
				if e.health <= 0:
					e.destroy()
					return false
	return true


func chase(delta: float) -> void:
	var direction: Vector2 = e.global_position.direction_to(e._target.global_position)
	if e.data.turn_rate > 0.0:
		e._heading = turn_towards(e._heading, direction, e.data.turn_rate * delta)
		direction = e._heading
	var velocity: Vector2 = direction * e.data.speed * e._speed_scale
	if e.data.weave_amplitude > 0.0:
		# Derivative of a sine sway: moves `weave_amplitude` px to each side.
		var omega: float = TAU * e.data.weave_frequency
		velocity += direction.orthogonal() * cos(e._age * omega) * e.data.weave_amplitude * omega
	move(velocity * delta)


func orbit(delta: float) -> void:
	e._orbit_radius = maxf(e._orbit_radius - e.data.orbit_close_in_speed * delta, 0.0)
	e._orbit_angle += e.data.orbit_angular_speed * e._speed_scale * delta
	var desired: Vector2 = e._target.global_position + Vector2.from_angle(e._orbit_angle) * e._orbit_radius
	move(e.global_position.move_toward(desired, e.data.speed * e._speed_scale * delta) - e.global_position)


## RANGED: approach when too far, back off when too close, always strafe.
func hold_range(delta: float) -> void:
	var to_target: Vector2 = e._target.global_position - e.global_position
	var distance: float = to_target.length()
	var direction: Vector2 = to_target / distance if distance > 0.0 else Vector2.RIGHT
	var radial: float = 0.0
	if distance > e.data.preferred_distance + e.data.distance_tolerance:
		radial = 1.0
	elif distance < e.data.preferred_distance - e.data.distance_tolerance:
		radial = -1.0
	var velocity: Vector2 = direction * radial * e.data.speed * e._speed_scale
	velocity += direction.orthogonal() * e._strafe_sign * e.data.strafe_speed * e._speed_scale
	var desired: Vector2 = e.global_position + velocity * delta
	var clamped: Vector2 = clamp_to_bounds(desired)
	if not clamped.is_equal_approx(desired):
		e._strafe_sign = -e._strafe_sign  # Hit the edge: slide the other way.
	e.global_position = clamped
	if e.data.aim_line and e._is_charging:
		e.rotation = e._aim.angle()  # Locked on the line it is about to fire along.
	else:
		e.rotation = direction.angle()  # Always faces (aims at) the target.


## Kamikaze variant: dives at the target, speeding up, with a turning limit
## so a late sidestep makes it overshoot and loop back.
func kamikaze_dive(delta: float) -> void:
	e._kamikaze_time += delta
	var ramp: float = clampf(e._kamikaze_time / e.affix.kamikaze_ramp_time, 0.0, 1.0)
	var speed: float = e.data.speed * lerpf(1.0, e.affix.kamikaze_top_speed, ramp) * e._speed_scale
	var direction: Vector2 = e.global_position.direction_to(e._target.global_position)
	e._heading = turn_towards(e._heading, direction, e.affix.kamikaze_turn_rate * delta)
	move(e._heading * speed * delta)
	e.queue_redraw()  # The core pulses faster as it speeds up.


## TRACE: straight lines; every trace_turn_interval (or at a wall) it turns
## 90° to the side where the target is.
func trace(delta: float) -> void:
	e._trace_timer -= delta
	if e._trace_timer <= 0.0:
		trace_turn()
	var desired: Vector2 = e.global_position + e._heading * e.data.speed * e._speed_scale * delta
	var clamped: Vector2 = clamp_to_bounds(desired)
	if not clamped.is_equal_approx(desired):
		trace_turn()
	e.global_position = clamped
	e.rotation = e._heading.angle()


func trace_turn() -> void:
	e._trace_timer = e.data.trace_turn_interval
	var to_target: Vector2 = e._target.global_position - e.global_position
	var side: Vector2 = e._heading.orthogonal()
	e._heading = side if side.dot(to_target) >= 0.0 else -side
	e._abilities.lay_trail_point()  # Keeps the corner sharp.


## The axis (right, left, down, up) closest to `direction`.
static func axis_towards(direction: Vector2) -> Vector2:
	if absf(direction.x) >= absf(direction.y):
		return Vector2.RIGHT if direction.x >= 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y >= 0.0 else Vector2.UP


static func turn_towards(from: Vector2, to: Vector2, max_angle: float) -> Vector2:
	var angle: float = from.angle_to(to)
	return from.rotated(clampf(angle, -max_angle, max_angle))


## DASH: approach, stop and mark the line, charge along it, drift a moment.
func dash(delta: float) -> void:
	match e._dash_state:
		Enemy.DashState.APPROACH:
			chase(delta)
			var reach: float = e.data.dash_range
			if e.global_position.distance_squared_to(e._target.global_position) <= reach * reach:
				if e.data.dash_blink_distance > 0.0:
					# Duelists: vanish and appear next to the ship, already marking the cut.
					NeonFx.ring(e.global_position, e.accent_color, e._radius * 2.0)
					var away: Vector2 = Vector2.from_angle(randf() * TAU) * e.data.dash_blink_distance
					e.global_position = clamp_to_bounds(e._target.global_position + away)
					Sfx.play_at(&"enemy_blink", e.global_position)
				e._aim = e.global_position.direction_to(e._target.global_position)
				e.rotation = e._aim.angle()
				e._dash_state = Enemy.DashState.WINDUP
				e._dash_timer = e.data.dash_windup
				Sfx.play_at(&"enemy_dash_windup", e.global_position)
				e.queue_redraw()
		Enemy.DashState.WINDUP:
			e._dash_timer -= delta
			e.queue_redraw()  # The line fills up as the charge gets closer.
			if e._dash_timer <= 0.0:
				e._dash_state = Enemy.DashState.DASH
				e._dash_left = e.data.dash_distance
				Sfx.play_at(&"enemy_dash", e.global_position)
				if e.data.dash_blink_distance > 0.0:
					Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
				e.queue_redraw()
		Enemy.DashState.DASH:
			var step: float = minf(e.data.dash_speed * e._speed_scale * delta, e._dash_left)
			e._dash_left -= step
			var desired: Vector2 = e.global_position + e._aim * step
			var clamped: Vector2 = clamp_to_bounds(desired)
			e.global_position = clamped
			var crashed: bool = not clamped.is_equal_approx(desired)
			# Rocks only count once it left the one it may have started over.
			if e.data.impact_burst_count > 0 and not crashed and e._dash_left < e.data.dash_distance - e._radius * 2.0:
				crashed = AsteroidField.touches_any(clamped, e._radius)
			if e._dash_left <= 0.0 or crashed:
				e._dash_state = Enemy.DashState.RECOVER
				e._dash_timer = e.data.dash_recover
				if crashed and e.data.impact_burst_count > 0:
					# Wallbreakers: the crash sends a ring of bullets out.
					e._weapons.release_ring(e.data.impact_burst_count, e.data.impact_burst_speed)
					Sfx.play_at(&"shockwave", e.global_position)
					NeonFx.ring(e.global_position, e.accent_color, e._radius * 3.0)
		Enemy.DashState.RECOVER:
			e._dash_timer -= delta
			var direction: Vector2 = e.global_position.direction_to(e._target.global_position)
			move(direction * e.data.speed * 0.3 * e._speed_scale * delta)
			if e._dash_timer <= 0.0:
				e._dash_state = Enemy.DashState.APPROACH


## BLINK: drift closer; near the end of each interval mark a spot next to the
## target, stand still glowing, then appear there.
func blink(delta: float) -> void:
	e._blink_timer -= delta
	if e._is_blink_marked:
		if e._blink_timer <= 0.0:
			e.global_position = e._blink_destination
			Sfx.play_at(&"enemy_blink", e.global_position)
			e.rotation = e.global_position.direction_to(e._target.global_position).angle()
			e._is_blink_marked = false
			e._blink_timer = e.data.blink_interval
			if e.data.blink_fires:
				e._fire_cooldown = e.data.fire_windup + Enemy.BLINK_RECOVER
			e.queue_redraw()
		return
	if e.data.blink_fires:
		e._weapons.update_fire(delta)
	if e._blink_timer <= e.data.blink_windup:
		var away: Vector2 = Vector2.from_angle(randf() * TAU) * e.data.blink_distance
		e._blink_destination = clamp_to_bounds(e._target.global_position + away)
		e._is_blink_marked = true
		e.queue_redraw()
		return
	if e.data.blink_interval - e._blink_timer > Enemy.BLINK_RECOVER:
		chase(delta)


func move(motion: Vector2) -> void:
	e.global_position += motion
	if motion.length_squared() > Enemy.MIN_MOVE_SQUARED:
		e.rotation = motion.angle()


func clamp_to_bounds(point: Vector2) -> Vector2:
	if not e.move_bounds.has_area():
		return point
	return point.clamp(e.move_bounds.position, e.move_bounds.end)
