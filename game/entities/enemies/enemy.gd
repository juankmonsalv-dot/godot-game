class_name Enemy
extends Area2D
## Generic pooled enemy. Its look and behavior come from an EnemyData resource.
## Collision: layer 2 (enemies), mask 1 (player).
## While pooled (inactive) its shape is disabled, so bullets and the player
## never touch an invisible enemy.
## Abilities that need other enemies (dropping mines or escorts, healing) are
## asked to the spawner through signals; the enemy never creates nodes.

## Emitted once when the enemy leaves play. The spawner returns it to the pool.
signal died(enemy: Enemy, killed_by_player: bool)
## Wants `count` enemies of `enemy_data` around `center` (they count for the wave).
signal spawn_requested(enemy_data: EnemyData, count: int, center: Vector2)
## Wants every other enemy within `radius` of `center` healed by `amount`.
signal heal_requested(source: Enemy, center: Vector2, radius: float, amount: int)

enum DashState { APPROACH, WINDUP, DASH, RECOVER }

const MIN_MOVE_SQUARED: float = 0.0001
const HEAL_FLASH_TIME: float = 0.35
const BLINK_RECOVER: float = 0.35
## Mines pulse faster during their last seconds.
const MINE_WARN_TIME: float = 2.0
const ENEMY_LAYER: int = 2
## Hit radius of the target for beams, fences and trails (the ship is 14).
const TARGET_RADIUS: float = 12.0
## Beams, fences and trails hurt a target at most this often (the ship also
## has its own invulnerability; this protects cores and other targets).
const HAZARD_HIT_COOLDOWN: float = 0.5
const LINK_SEARCH_INTERVAL: float = 0.4
const LINK_WIDTH: float = 6.0
## A link breaks when partners drift further than link_range times this.
const LINK_BREAK_FACTOR: float = 1.3
const TRAIL_STEP: float = 20.0
const TRAIL_WIDTH: float = 6.0
## Ghosts flicker this long before turning solid again.
const PHASE_WARN_TIME: float = 0.4
const GUARD_FLASH_TIME: float = 0.15
## White flash when hit: how long and how bright (above 1 = it glows).
const HIT_FLASH_TIME: float = 0.07
const HIT_FLASH_COLOR := Color(2.6, 2.6, 2.6)
## Launchers glow this long before dropping what they carry (missiles).
const SPAWN_WARN_TIME: float = 0.6

## Every linker in play, so partners find each other without asking the spawner.
static var _linkers: Array[Enemy] = []

var data: EnemyData
## Variant on top of the type (Overcharged, Kamikaze, Titan). Null = plain.
var affix: EnemyAffix
var health: int = 0
## Health when it appeared (after the floor's health multiplier).
var max_health: int = 0
## Fraction of decimal damage not removed yet (see _whole_damage).
var _damage_carry: float = 0.0
var shield: int = 0
## Most shield it can hold: shield_max, or more if a shieldbearer granted it.
var shield_cap: int = 0
var is_active: bool = false
## Enemies that are not CHASE or ORBIT stay inside this rect (global
## coordinates) so they never hide behind the arena walls. Empty = no limit.
var move_bounds: Rect2 = Rect2()
## Bounty target (item Cazarrecompensas): drawn with a gold ring. Cleared on activate.
var is_marked: bool = false:
	set(value):
		is_marked = value
		queue_redraw()

var _target: Node2D
var _projectiles: EnemyProjectilePool
## Floor damage multiplier for contact hits and bullets (see get_scaled_damage).
var _damage_scale: float = 1.0
## Difficulty experiments (issue #63, see set_difficulty): bullet speed factor
## and whether it aims where the target is going.
var _projectile_speed_scale: float = 1.0
var _predictive: bool = false
var _speed_scale: float = 1.0
## Speed from the floor, before temporary slows (set_speed_factor).
var _base_speed_scale: float = 1.0
var _age: float = 0.0
var _orbit_angle: float = 0.0
var _orbit_radius: float = 0.0
var _strafe_sign: float = 1.0
var _fire_cooldown: float = 0.0
var _is_charging: bool = false
var _aim: Vector2 = Vector2.RIGHT
var _spin_angle: float = 0.0
var _dash_state: DashState = DashState.APPROACH
var _dash_timer: float = 0.0
var _dash_left: float = 0.0
var _blink_timer: float = 0.0
var _blink_destination: Vector2 = Vector2.ZERO
var _is_blink_marked: bool = false
var _shield_wait: float = 0.0
var _shield_progress: float = 0.0
var _spawn_timer: float = 0.0
var _spawned: int = 0
var _heal_timer: float = 0.0
var _heal_flash: float = 0.0
var _jam_timer: float = 0.0
var _life_left: float = 0.0
var _shape: CircleShape2D = CircleShape2D.new()
## Pixel art (shared, cached) for this kind, size and variant of enemy.
var _art: PixelShipArt
## Size the art was built for (data.radius × affix size).
var _radius: float = 0.0
var _contact_damage: int = 0
var _fire_interval: float = 1.0
var _speed_factor: float = 1.0
var _ghost_speed: float = 1.0
## Movement direction for turn-limited steering (missiles, bulwarks, tracers).
var _heading: Vector2 = Vector2.RIGHT
var _kamikaze_time: float = 0.0
var _hazard_cooldown: float = 0.0
var _beam_left: float = 0.0
var _beam_angle: float = 0.0
var _beam_sign: float = 1.0
var _partner: Enemy
var _link_search: float = 0.0
var _phase_timer: float = 0.0
var _is_ghost: bool = false
var _guard_cos: float = 1.0
var _guard_flash: float = 0.0
var _trace_timer: float = 0.0
## Trail pieces in global coordinates, oldest first, with the age they were laid.
var _trail_points: PackedVector2Array = PackedVector2Array()
var _trail_times: PackedFloat32Array = PackedFloat32Array()
var _well_id: int = -1
## Seconds left of the white flash after a hit (NeonFx look).
var _hit_flash: float = 0.0

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # crisp pixel art sprite
	_collision.shape = _shape
	body_entered.connect(_on_contact)
	if not is_active:
		_set_active(false)


## Called by the spawner when taking the enemy out of the pool.
## `projectiles` is where it fires; without it it never shoots.
## `health_scale`, `speed_scale` and `damage_scale` come from the floor (later floors are tougher).
## `enemy_affix` turns it into a variant (null = plain).
func activate(enemy_data: EnemyData, target: Node2D, spawn_position: Vector2,
		projectiles: EnemyProjectilePool = null, health_scale: float = 1.0, speed_scale: float = 1.0,
		damage_scale: float = 1.0, enemy_affix: EnemyAffix = null) -> void:
	var size: float = enemy_data.radius * (enemy_affix.size_multiplier if enemy_affix != null else 1.0)
	if data != enemy_data or not is_equal_approx(_radius, size):
		data = enemy_data
		_radius = size
		_shape.radius = size
	affix = enemy_affix
	# Variants get their colour as the sprite's outline.
	_art = PixelShipArt.get_art(ShipDesigns.for_enemy(data.id, data.look), size,
			affix.aura_color if affix != null else Color.TRANSPARENT)
	var affix_health: float = 1.0
	var affix_speed: float = 1.0
	var affix_fire_rate: float = 1.0
	_contact_damage = data.contact_damage
	if affix != null:
		affix_health = affix.health_multiplier
		affix_speed = affix.speed_multiplier
		affix_fire_rate = affix.fire_rate_multiplier
		_contact_damage = maxi(0, _contact_damage + affix.contact_damage_bonus)
	max_health = maxi(1, ceili(float(data.max_health) * health_scale * affix_health * Balance.ENEMY_HEALTH_TUNING))
	health = max_health
	_damage_carry = 0.0
	shield = data.shield_max
	shield_cap = data.shield_max
	_fire_interval = data.fire_interval / affix_fire_rate
	_base_speed_scale = speed_scale * affix_speed
	_speed_factor = 1.0
	_ghost_speed = 1.0
	_speed_scale = _base_speed_scale
	_damage_scale = damage_scale
	_projectile_speed_scale = 1.0
	_predictive = false
	is_marked = false
	_target = target
	_projectiles = projectiles
	global_position = spawn_position
	_age = randf() * 10.0  # Desyncs the weave of a squad.
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	# First shot after a random part of the interval (plus the windup), so a
	# squad of turrets does not fire in unison.
	_fire_cooldown = data.fire_windup + randf_range(0.5, 1.0) * _fire_interval
	_is_charging = false
	_spin_angle = randf() * TAU
	_dash_state = DashState.APPROACH
	_dash_timer = 0.0
	_blink_timer = randf_range(0.6, 1.0) * data.blink_interval
	_is_blink_marked = false
	_shield_wait = 0.0
	_shield_progress = 0.0
	_spawn_timer = randf_range(0.5, 1.0) * data.spawn_interval
	_spawned = 0
	_heal_timer = randf_range(0.5, 1.0) * data.heal_interval
	_heal_flash = 0.0
	_jam_timer = randf_range(0.6, 1.0) * data.jam_interval
	_life_left = data.lifetime
	_kamikaze_time = 0.0
	_hazard_cooldown = 0.0
	_beam_left = 0.0
	_beam_sign = 1.0
	_partner = null
	_link_search = 0.0
	_phase_timer = randf_range(0.3, 1.0) * data.phase_solid_time
	_is_ghost = false
	_guard_cos = cos(deg_to_rad(data.guard_degrees))
	_guard_flash = 0.0
	_trace_timer = data.trace_turn_interval
	_trail_points.clear()
	_trail_times.clear()
	if is_instance_valid(target):
		var offset: Vector2 = spawn_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = offset.length()
		rotation = (-offset).angle()
		_aim = (-offset).normalized() if offset != Vector2.ZERO else Vector2.RIGHT
	_heading = _aim
	if data.behavior == EnemyData.Behavior.TRACE:
		_heading = _axis_towards(_aim)
		rotation = _heading.angle()
	queue_redraw()
	_set_active(true)
	if data.links():
		_linkers.append(self)
	if data.pulls():
		_well_id = GravityField.add_well(global_position, data.pull_strength, data.pull_max, 0.0)


## Enemies resist a black hole's pull (the ship feels all of it).
const TIDAL_PULL_SCALE: float = 0.55
## Share of max health lost per second inside a black hole's horizon.
const TIDAL_DAMAGE_FRACTION: float = 0.35
var _tidal_damage: float = 0.0


func take_damage(raw_amount: float) -> void:
	if not is_active or raw_amount <= 0.0 or _is_ghost:
		return
	if data.guard_degrees > 0.0 and _is_guarded():
		_guard_flash = GUARD_FLASH_TIME
		queue_redraw()
		Sfx.play_at(&"hit_guard", global_position)
		return
	var amount: int = _whole_damage(raw_amount)
	if amount <= 0:
		return
	if shield > 0:
		var absorbed: int = mini(shield, amount)
		shield -= absorbed
		amount -= absorbed
		_shield_wait = data.shield_regen_delay
		_shield_progress = 0.0
		queue_redraw()
	if amount <= 0:
		return
	NeonFx.damage_number(self, mini(amount, health))
	health -= amount
	if health <= 0:
		_die(true)
	elif _hit_flash <= 0.0:
		_hit_flash = HIT_FLASH_TIME
		modulate = HIT_FLASH_COLOR
	else:
		_hit_flash = HIT_FLASH_TIME


## Multiplies current and max health (at least 1). Floor effects use it right
## after the enemy appears.
func scale_health(factor: float) -> void:
	max_health = maxi(1, ceili(float(max_health) * factor))
	health = mini(max_health, maxi(1, ceili(float(health) * factor)))


## Temporary slow or haste on top of the floor's speed (1 = normal).
func set_speed_factor(factor: float) -> void:
	_speed_factor = factor
	_speed_scale = _base_speed_scale * _speed_factor * _ghost_speed


## True while it ignores bullets and contact (phasers between solid spells).
func is_ghost() -> bool:
	return _is_ghost


## Linked partner (linkers), or null.
func get_partner() -> Enemy:
	return _partner


## New target to chase, orbit or shoot (events: the core, back to the ship).
func set_target(target: Node2D) -> void:
	_target = target
	if is_instance_valid(target):
		var offset: Vector2 = global_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = maxf(offset.length(), data.radius * 4.0) if data != null else offset.length()


## Stretches the wait before the first shot (2 = twice as long).
## Floor difficulty on top of activate() (issue #63): fires `fire_rate` times
## as often, its bullets fly `projectile_speed` times faster and, if
## `predictive`, it aims where the target will be when the bullet arrives.
func set_difficulty(fire_rate: float, projectile_speed: float, predictive: bool) -> void:
	fire_rate = maxf(fire_rate, 0.1)
	_fire_interval /= fire_rate
	_fire_cooldown = data.fire_windup + maxf(0.0, _fire_cooldown - data.fire_windup) / fire_rate
	_projectile_speed_scale = maxf(projectile_speed, 0.1)
	_predictive = predictive


func is_predictive() -> bool:
	return _predictive


func get_fire_interval() -> float:
	return _fire_interval


func delay_first_shot(factor: float) -> void:
	_fire_cooldown *= factor


## Adds shield points up to `cap` (shieldbearers call this through the spawner).
func grant_shield(amount: int, cap: int) -> void:
	if not is_active or amount <= 0:
		return
	shield_cap = maxi(shield_cap, maxi(data.shield_max, cap))
	if shield < shield_cap:
		shield = mini(shield_cap, shield + amount)
		queue_redraw()


## Heals up to the health it appeared with. Healers call this through the spawner.
func heal(amount: int) -> void:
	if is_active and amount > 0 and health < max_health:
		health = mini(max_health, health + amount)


## Destroyed by the environment (black hole, meteor): counts as a death,
## not as a kill by the player (no scrap, no split, no death burst).
func destroy() -> void:
	if is_active:
		_die(false)


## Removes the enemy silently (no died signal). Used when a wave is aborted.
func despawn() -> void:
	_set_active(false)


func _physics_process(delta: float) -> void:
	if _hit_flash > 0.0:
		_hit_flash -= delta
		if _hit_flash <= 0.0:
			modulate = Color.WHITE
	if not is_instance_valid(_target):
		return
	_age += delta
	if affix != null and affix.kamikaze:
		_kamikaze_dive(delta)
	else:
		match data.behavior:
			EnemyData.Behavior.CHASE:
				_chase(delta)
			EnemyData.Behavior.ORBIT:
				_orbit(delta)
			EnemyData.Behavior.RANGED:
				if _beam_left > 0.0:
					_update_beam(delta)
				else:
					_hold_range(delta)
					_update_fire(delta)
			EnemyData.Behavior.DASH:
				_dash(delta)
			EnemyData.Behavior.BLINK:
				_blink(delta)
			EnemyData.Behavior.TRACE:
				_trace(delta)
	if _well_id >= 0:
		GravityField.update_well(_well_id, global_position, data.pull_strength)
	elif GravityField.well_count > 0 and not (affix != null and affix.nature_immune):
		global_position += GravityField.pull_at(global_position) * (delta * TIDAL_PULL_SCALE)
		if GravityField.is_swallowed(global_position):
			# The horizon crushes instead of deleting: tough enemies survive
			# a brush with it, weak ones do not.
			_tidal_damage += float(max_health) * TIDAL_DAMAGE_FRACTION * delta
			var whole: int = int(_tidal_damage)
			if whole > 0:
				_tidal_damage -= float(whole)
				health -= whole
				modulate = HIT_FLASH_COLOR
				_hit_flash = HIT_FLASH_TIME
				if health <= 0:
					destroy()
					return
	_update_abilities(delta)


func _chase(delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(_target.global_position)
	if data.turn_rate > 0.0:
		_heading = _turn_towards(_heading, direction, data.turn_rate * delta)
		direction = _heading
	var velocity: Vector2 = direction * data.speed * _speed_scale
	if data.weave_amplitude > 0.0:
		# Derivative of a sine sway: moves `weave_amplitude` px to each side.
		var omega: float = TAU * data.weave_frequency
		velocity += direction.orthogonal() * cos(_age * omega) * data.weave_amplitude * omega
	_move(velocity * delta)


func _orbit(delta: float) -> void:
	_orbit_radius = maxf(_orbit_radius - data.orbit_close_in_speed * delta, 0.0)
	_orbit_angle += data.orbit_angular_speed * _speed_scale * delta
	var desired: Vector2 = _target.global_position + Vector2.from_angle(_orbit_angle) * _orbit_radius
	_move(global_position.move_toward(desired, data.speed * _speed_scale * delta) - global_position)


## RANGED: approach when too far, back off when too close, always strafe.
func _hold_range(delta: float) -> void:
	var to_target: Vector2 = _target.global_position - global_position
	var distance: float = to_target.length()
	var direction: Vector2 = to_target / distance if distance > 0.0 else Vector2.RIGHT
	var radial: float = 0.0
	if distance > data.preferred_distance + data.distance_tolerance:
		radial = 1.0
	elif distance < data.preferred_distance - data.distance_tolerance:
		radial = -1.0
	var velocity: Vector2 = direction * radial * data.speed * _speed_scale
	velocity += direction.orthogonal() * _strafe_sign * data.strafe_speed * _speed_scale
	var desired: Vector2 = global_position + velocity * delta
	var clamped: Vector2 = _clamp_to_bounds(desired)
	if not clamped.is_equal_approx(desired):
		_strafe_sign = -_strafe_sign  # Hit the edge: slide the other way.
	global_position = clamped
	if data.aim_line and _is_charging:
		rotation = _aim.angle()  # Locked on the line it is about to fire along.
	else:
		rotation = direction.angle()  # Always faces (aims at) the target.


func _update_fire(delta: float) -> void:
	if _projectiles == null:
		return
	var in_range: bool = global_position.distance_squared_to(_target.global_position) <= data.fire_range * data.fire_range
	if not in_range:
		# Out of range: wait, and show the full windup again once back in range.
		_fire_cooldown = maxf(_fire_cooldown, data.fire_windup)
		_set_charging(false)
		return
	_fire_cooldown -= delta
	var charging: bool = _fire_cooldown <= data.fire_windup
	if charging and not _is_charging:
		# Lined shots lock now and fire after the rest of the windup.
		_aim = _aim_direction(maxf(_fire_cooldown, 0.0) if data.aim_line else 0.0)
	_set_charging(charging)
	if _fire_cooldown <= 0.0:
		_fire()
		_fire_cooldown += _fire_interval
		_set_charging(false)


func _fire() -> void:
	if data.has_beam():
		_beam_left = data.beam_duration
		Sfx.play_variant_at(&"enemy_beam", data.id, global_position)
		_beam_angle = _aim.angle()
		# Sweeps towards where the target went while the line was showing.
		var to_target: Vector2 = global_position.direction_to(_target.global_position)
		_beam_sign = 1.0 if _aim.angle_to(to_target) >= 0.0 else -1.0
		rotation = _beam_angle
		queue_redraw()
		return
	var count: int = data.burst_count
	Sfx.play_variant_at(&"enemy_shot", data.id, global_position)
	if data.ring_pattern:
		for i: int in count:
			_shoot(Vector2.from_angle(_spin_angle + TAU * float(i) / float(count)), data.projectile_speed)
		_spin_angle = wrapf(_spin_angle + deg_to_rad(data.spin_degrees_per_shot), 0.0, TAU)
		return
	var aim: Vector2 = _aim if data.aim_line else _aim_direction(0.0)
	var spread: float = deg_to_rad(data.burst_spread_degrees)
	for i: int in count:
		var t: float = 0.0 if count == 1 else float(i) / float(count - 1) - 0.5
		_shoot(aim.rotated(t * spread), data.projectile_speed)


## `base` damage times the floor multiplier, rounded; never below 1 if `base` hurts.
func get_scaled_damage(base: int) -> int:
	if base <= 0:
		return 0
	return maxi(1, roundi(float(base) * _damage_scale))


## Towards the target or, for predictive enemies, towards where the target will
## be when a bullet fired `delay` seconds from now reaches it (straight-line guess).
func _aim_direction(delay: float) -> Vector2:
	var target_position: Vector2 = _target.global_position
	if not _predictive or not (_target is CharacterBody2D):
		return global_position.direction_to(target_position)
	var target_velocity: Vector2 = (_target as CharacterBody2D).velocity
	var bullet_speed: float = data.projectile_speed * _projectile_speed_scale * _projectiles.speed_factor
	var start: Vector2 = target_position + target_velocity * delay
	var flight: float = _intercept_time(start - global_position, target_velocity, bullet_speed)
	return global_position.direction_to(start + target_velocity * flight)


## Time for a bullet at `speed` from the origin to meet a point at `offset`
## moving at `velocity`. Without a solution (target outruns the bullet), the
## time to reach where it is now. Capped so far shots do not aim wildly.
static func _intercept_time(offset: Vector2, velocity: Vector2, speed: float) -> float:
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


func _shoot(direction: Vector2, speed: float) -> void:
	speed *= _projectile_speed_scale
	_projectiles.fire(global_position + direction * _radius, direction, speed,
			get_scaled_damage(data.projectile_damage), data.projectile_lifetime, data.projectile_color)


## Sweepers: stand still while the laser turns, then go back to strafing.
func _update_beam(delta: float) -> void:
	_beam_left -= delta
	_beam_angle += deg_to_rad(data.beam_sweep_degrees) * _beam_sign * delta
	rotation = _beam_angle
	var direction: Vector2 = Vector2.from_angle(_beam_angle)
	var start: Vector2 = global_position + direction * _radius
	_hurt_if_near_segment(start, global_position + direction * data.beam_length,
			data.beam_width * 0.5, data.projectile_damage)
	queue_redraw()
	if _beam_left <= 0.0:
		_beam_left = 0.0
		_fire_cooldown = _fire_interval


## Kamikaze variant: dives at the target, speeding up, with a turning limit
## so a late sidestep makes it overshoot and loop back.
func _kamikaze_dive(delta: float) -> void:
	_kamikaze_time += delta
	var ramp: float = clampf(_kamikaze_time / affix.kamikaze_ramp_time, 0.0, 1.0)
	var speed: float = data.speed * lerpf(1.0, affix.kamikaze_top_speed, ramp) * _speed_scale
	var direction: Vector2 = global_position.direction_to(_target.global_position)
	_heading = _turn_towards(_heading, direction, affix.kamikaze_turn_rate * delta)
	_move(_heading * speed * delta)
	queue_redraw()  # The core pulses faster as it speeds up.


## TRACE: straight lines; every trace_turn_interval (or at a wall) it turns
## 90° to the side where the target is.
func _trace(delta: float) -> void:
	_trace_timer -= delta
	if _trace_timer <= 0.0:
		_trace_turn()
	var desired: Vector2 = global_position + _heading * data.speed * _speed_scale * delta
	var clamped: Vector2 = _clamp_to_bounds(desired)
	if not clamped.is_equal_approx(desired):
		_trace_turn()
	global_position = clamped
	rotation = _heading.angle()


func _trace_turn() -> void:
	_trace_timer = data.trace_turn_interval
	var to_target: Vector2 = _target.global_position - global_position
	var side: Vector2 = _heading.orthogonal()
	_heading = side if side.dot(to_target) >= 0.0 else -side
	_lay_trail_point()  # Keeps the corner sharp.


## The axis (right, left, down, up) closest to `direction`.
func _axis_towards(direction: Vector2) -> Vector2:
	if absf(direction.x) >= absf(direction.y):
		return Vector2.RIGHT if direction.x >= 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y >= 0.0 else Vector2.UP


func _turn_towards(from: Vector2, to: Vector2, max_angle: float) -> Vector2:
	var angle: float = from.angle_to(to)
	return from.rotated(clampf(angle, -max_angle, max_angle))


## Front guard: the ship is within guard_degrees of where it faces.
func _is_guarded() -> bool:
	if not is_instance_valid(_target):
		return false
	var to_target: Vector2 = global_position.direction_to(_target.global_position)
	return Vector2.from_angle(rotation).dot(to_target) >= _guard_cos


## Beams, fences and trails: hurts the target if it is within `half_width`
## of the segment a-b (with its own radius), at most every HAZARD_HIT_COOLDOWN.
func _hurt_if_near_segment(a: Vector2, b: Vector2, half_width: float, amount: int) -> bool:
	if _hazard_cooldown > 0.0 or amount <= 0:
		return false
	var point: Vector2 = _target.global_position
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, a, b)
	var reach: float = half_width + TARGET_RADIUS
	if point.distance_squared_to(closest) > reach * reach:
		return false
	if _target.has_method(&"take_damage"):
		_target.call(&"take_damage", get_scaled_damage(amount))
	_hazard_cooldown = HAZARD_HIT_COOLDOWN
	return true


## DASH: approach, stop and mark the line, charge along it, drift a moment.
func _dash(delta: float) -> void:
	match _dash_state:
		DashState.APPROACH:
			_chase(delta)
			var reach: float = data.dash_range
			if global_position.distance_squared_to(_target.global_position) <= reach * reach:
				_aim = global_position.direction_to(_target.global_position)
				rotation = _aim.angle()
				_dash_state = DashState.WINDUP
				_dash_timer = data.dash_windup
				Sfx.play_at(&"enemy_dash_windup", global_position)
				queue_redraw()
		DashState.WINDUP:
			_dash_timer -= delta
			queue_redraw()  # The line fills up as the charge gets closer.
			if _dash_timer <= 0.0:
				_dash_state = DashState.DASH
				_dash_left = data.dash_distance
				Sfx.play_at(&"enemy_dash", global_position)
				queue_redraw()
		DashState.DASH:
			var step: float = minf(data.dash_speed * _speed_scale * delta, _dash_left)
			_dash_left -= step
			var desired: Vector2 = global_position + _aim * step
			var clamped: Vector2 = _clamp_to_bounds(desired)
			global_position = clamped
			if _dash_left <= 0.0 or not clamped.is_equal_approx(desired):
				_dash_state = DashState.RECOVER
				_dash_timer = data.dash_recover
		DashState.RECOVER:
			_dash_timer -= delta
			var direction: Vector2 = global_position.direction_to(_target.global_position)
			_move(direction * data.speed * 0.3 * _speed_scale * delta)
			if _dash_timer <= 0.0:
				_dash_state = DashState.APPROACH


## BLINK: drift closer; near the end of each interval mark a spot next to the
## target, stand still glowing, then appear there.
func _blink(delta: float) -> void:
	_blink_timer -= delta
	if _is_blink_marked:
		if _blink_timer <= 0.0:
			global_position = _blink_destination
			Sfx.play_at(&"enemy_blink", global_position)
			rotation = global_position.direction_to(_target.global_position).angle()
			_is_blink_marked = false
			_blink_timer = data.blink_interval
			if data.blink_fires:
				_fire_cooldown = data.fire_windup + BLINK_RECOVER
			queue_redraw()
		return
	if data.blink_fires:
		_update_fire(delta)
	if _blink_timer <= data.blink_windup:
		var away: Vector2 = Vector2.from_angle(randf() * TAU) * data.blink_distance
		_blink_destination = _clamp_to_bounds(_target.global_position + away)
		_is_blink_marked = true
		queue_redraw()
		return
	if data.blink_interval - _blink_timer > BLINK_RECOVER:
		_chase(delta)


func _update_abilities(delta: float) -> void:
	if _hazard_cooldown > 0.0:
		_hazard_cooldown -= delta
	if data.phases():
		_update_phase(delta)
	if data.links():
		_update_link(delta)
	if data.leaves_trail():
		_update_trail()
	if _guard_flash > 0.0:
		_guard_flash -= delta
		queue_redraw()
	if data.shield_max > 0 and shield < data.shield_max:
		_shield_wait -= delta
		if _shield_wait <= 0.0:
			_shield_progress += data.shield_regen_rate * delta
			if _shield_progress >= 1.0:
				var gained: int = int(_shield_progress)
				_shield_progress -= float(gained)
				shield = mini(data.shield_max, shield + gained)
				queue_redraw()
	if data.spawns_enemies() and (data.spawn_limit == 0 or _spawned < data.spawn_limit):
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer += data.spawn_interval
			var count: int = data.spawn_count
			if data.spawn_limit > 0:
				count = mini(count, data.spawn_limit - _spawned)
			_spawned += count
			spawn_requested.emit(data.spawn_enemy, count, global_position)
		if data.look == EnemyData.Look.POD and _spawn_timer <= SPAWN_WARN_TIME:
			queue_redraw()  # Tubes glow before a launch.
	if data.heals():
		_heal_timer -= delta
		if _heal_timer <= 0.0:
			_heal_timer += data.heal_interval
			_heal_flash = HEAL_FLASH_TIME
			heal_requested.emit(self, global_position, data.heal_radius, data.heal_amount)
		if _heal_flash > 0.0:
			_heal_flash -= delta
			queue_redraw()
	if data.jams_cards() or data.drains_energy():
		_tick_card_attacks(delta)
	if data.lifetime > 0.0:
		_life_left -= delta
		if _life_left <= MINE_WARN_TIME or data.look == EnemyData.Look.MINE:
			queue_redraw()
		if _life_left <= 0.0:
			_die(false)


## Phasers: solid for phase_solid_time, ghost for phase_ghost_time. A ghost
## leaves the enemies layer, so bullets and homing never see it.
func _update_phase(delta: float) -> void:
	_phase_timer -= delta
	if _is_ghost and _phase_timer <= PHASE_WARN_TIME:
		queue_redraw()  # Flickers before turning solid.
	if _phase_timer > 0.0:
		return
	_set_ghost(not _is_ghost)


func _set_ghost(value: bool) -> void:
	_is_ghost = value
	_phase_timer = data.phase_ghost_time if value else data.phase_solid_time
	_ghost_speed = data.phase_ghost_speed if value else 1.0
	_speed_scale = _base_speed_scale * _speed_factor * _ghost_speed
	set_deferred(&"collision_layer", 0 if value else ENEMY_LAYER)
	queue_redraw()


## Linkers: find a free partner of the same type, keep apart from it and hurt
## the target where the fence between them crosses it.
func _update_link(delta: float) -> void:
	if _partner == null:
		_link_search -= delta
		if _link_search <= 0.0:
			_link_search = LINK_SEARCH_INTERVAL
			_find_partner()
		return
	var offset: Vector2 = _partner.global_position - global_position
	var distance: float = offset.length()
	if distance > data.link_range * LINK_BREAK_FACTOR:
		_unlink()
		return
	if distance < data.link_spacing and distance > 0.0:
		global_position = _clamp_to_bounds(global_position - offset / distance * data.speed * 0.6 * _speed_scale * delta)
	if get_instance_id() < _partner.get_instance_id():
		# One of the pair owns the fence: it checks hits and draws it.
		_hurt_if_near_segment(global_position, _partner.global_position, LINK_WIDTH * 0.5, data.link_damage)
		queue_redraw()


func _find_partner() -> void:
	var best: Enemy = null
	var best_distance: float = data.link_range * data.link_range
	for other: Enemy in _linkers:
		if other == self or other._partner != null or other.data != data:
			continue
		var distance: float = global_position.distance_squared_to(other.global_position)
		if distance <= best_distance:
			best = other
			best_distance = distance
	if best != null:
		_partner = best
		best._partner = self
		queue_redraw()
		best.queue_redraw()


func _unlink() -> void:
	if _partner != null:
		_partner._partner = null
		_partner._link_search = LINK_SEARCH_INTERVAL
		_partner.queue_redraw()
		_partner = null
	_link_search = LINK_SEARCH_INTERVAL
	queue_redraw()


## Tracers: lays a point every TRAIL_STEP pixels, forgets old ones and
## hurts the target where the trail crosses it.
func _update_trail() -> void:
	if _trail_points.is_empty() or _trail_points[_trail_points.size() - 1].distance_squared_to(global_position) >= TRAIL_STEP * TRAIL_STEP:
		_lay_trail_point()
	var expire: float = _age - data.trail_duration
	var old: int = 0
	while old < _trail_times.size() and _trail_times[old] < expire:
		old += 1
	if old > 0:
		_trail_points = _trail_points.slice(old)
		_trail_times = _trail_times.slice(old)
	queue_redraw()
	if _hazard_cooldown > 0.0:
		return
	# The whole trail is behind it: a target further than its length is safe.
	var reach: float = data.speed * _speed_scale * data.trail_duration + TRAIL_WIDTH + TARGET_RADIUS
	if global_position.distance_squared_to(_target.global_position) > reach * reach:
		return
	# The newest segments are right behind the body: skip them, contact covers it.
	for i: int in _trail_points.size() - 2:
		if _hurt_if_near_segment(_trail_points[i], _trail_points[i + 1], TRAIL_WIDTH * 0.5, data.trail_damage):
			break


func _lay_trail_point() -> void:
	if data.leaves_trail():
		_trail_points.append(global_position)
		_trail_times.append(_age)


func _move(motion: Vector2) -> void:
	global_position += motion
	if motion.length_squared() > MIN_MOVE_SQUARED:
		rotation = motion.angle()


func _clamp_to_bounds(point: Vector2) -> Vector2:
	if not move_bounds.has_area():
		return point
	return point.clamp(move_bounds.position, move_bounds.end)


func _set_charging(value: bool) -> void:
	if _is_charging != value:
		_is_charging = value
		queue_redraw()


func _draw() -> void:
	if data == null:
		return
	var r: float = _radius
	_draw_hazards()
	_draw_warnings(r)
	var alpha: float = 1.0
	if data.lifetime > 0.0 and _life_left <= MINE_WARN_TIME:
		alpha = 0.35 + 0.65 * absf(sin(_age * 12.0))  # About to vanish.
	if _is_ghost:
		alpha = 0.18
		if _phase_timer <= PHASE_WARN_TIME:
			alpha = 0.2 + 0.6 * absf(sin(_age * 30.0))  # About to turn solid.
	_art.draw(self, alpha, _core_color())
	if affix != null:
		_draw_affix(r)
	match data.look:
		EnemyData.Look.BULWARK:
			var guard: float = deg_to_rad(data.guard_degrees)
			var shield_color: Color = Color.WHITE if _guard_flash > 0.0 else Color(0.5, 0.9, 1.0, 0.9)
			draw_arc(Vector2.ZERO, r * 1.4, -guard, guard, 16, ShipArt.glow(shield_color, self, 0.75), 4.0 if _guard_flash > 0.0 else 3.0)
		EnemyData.Look.MAGNET:
			var spin: float = _age * 3.0
			draw_arc(Vector2.ZERO, r * 1.6, spin, spin + PI * 0.6, 12, Color(data.color, 0.6), 2.0)
			draw_arc(Vector2.ZERO, r * 1.6, spin + PI, spin + PI * 1.6, 12, Color(data.color, 0.6), 2.0)
	if _is_charging:  # Any shooter glows while it charges a shot.
		draw_arc(Vector2.ZERO, r * 1.35, 0.0, TAU, 24, ShipArt.glow(data.projectile_color, self), 2.0)
	if is_marked:
		draw_arc(Vector2.ZERO, r * 1.8, 0.0, TAU, 24, Color(1.0, 0.85, 0.2), 3.0)
		draw_circle(Vector2.ZERO, r * 0.3, Color(1.0, 0.85, 0.2))
	if shield > 0 and shield_cap > 0:
		var fraction: float = clampf(float(shield) / float(shield_cap), 0.0, 1.0)
		draw_arc(Vector2.ZERO, r * 1.45, 0.0, TAU, 28, Color(0.5, 0.85, 1.0, 0.35 + 0.55 * fraction), 1.5 + 3.0 * fraction)


## Colour of the glowing cores: it shows the state (charging, hot, linked).
## Transparent = the enemy's own colour.
func _core_color() -> Color:
	match data.look:
		EnemyData.Look.TURRET:
			return Color.WHITE if _is_charging else Color.TRANSPARENT
		EnemyData.Look.BOMB:
			return data.projectile_color
		EnemyData.Look.MINE:
			var pulse: float = 0.5 + 0.5 * sin(_age * (14.0 if _life_left <= MINE_WARN_TIME else 5.0))
			return data.color.lerp(Color.WHITE, pulse)
		EnemyData.Look.MEDIC:
			return Color.WHITE
		EnemyData.Look.LINKER:
			return Color.WHITE if _partner != null else data.color.darkened(0.5)
		EnemyData.Look.POD:
			return data.projectile_color if _spawn_timer <= SPAWN_WARN_TIME else data.color.darkened(0.4)
	return Color.TRANSPARENT


## Variant marks (the sprite's outline is already in the variant's colour): sparks
## (Overcharged) or a hot core that pulses faster as it speeds up (Kamikaze).
func _draw_affix(r: float) -> void:
	if affix.nature_immune:
		draw_arc(Vector2.ZERO, r * 1.35, 0.0, TAU, 24, Color(affix.aura_color, 0.8), 2.5)
		draw_arc(Vector2.ZERO, r * 1.2, _age * 1.5, _age * 1.5 + PI, 12, affix.aura_color, 2.0)
	elif affix.kamikaze:
		var pulse: float = 0.5 + 0.5 * sin(_age * (8.0 + 16.0 * minf(_kamikaze_time / affix.kamikaze_ramp_time, 1.0)))
		draw_circle(Vector2.ZERO, r * 0.4, affix.aura_color.lerp(Color.WHITE, pulse))
	elif affix.speed_multiplier > 1.0:
		var spark: float = fmod(_age * 7.0, TAU)
		draw_arc(Vector2.ZERO, r * 1.3, spark, spark + 0.9, 6, affix.aura_color, 2.0)
		draw_arc(Vector2.ZERO, r * 1.3, spark + PI, spark + PI + 0.9, 6, affix.aura_color, 2.0)


## Beams, fences and trails: drawn in global coordinates, under everything.
func _draw_hazards() -> void:
	if _beam_left > 0.0:
		var flicker: float = 0.8 + 0.2 * sin(_age * 40.0)
		draw_line(Vector2(_radius, 0.0), Vector2(data.beam_length, 0.0), Color(data.projectile_color, 0.45 * flicker), data.beam_width * 1.8)
		draw_line(Vector2(_radius, 0.0), Vector2(data.beam_length, 0.0), Color(1.0, 1.0, 1.0, 0.9 * flicker), data.beam_width * 0.4)
	if _partner != null and get_instance_id() < _partner.get_instance_id():
		var end: Vector2 = to_local(_partner.global_position)
		var pulse: float = 0.6 + 0.4 * sin(_age * 10.0)
		draw_line(Vector2.ZERO, end, Color(data.color, 0.35 * pulse), LINK_WIDTH * 2.5)
		draw_line(Vector2.ZERO, end, Color(1.0, 1.0, 1.0, 0.8 * pulse), LINK_WIDTH * 0.5)
	if _trail_points.size() >= 2:
		draw_set_transform_matrix(global_transform.affine_inverse())
		var points: PackedVector2Array = _trail_points.duplicate()
		points.append(global_position)
		draw_polyline(points, Color(data.color, 0.35), TRAIL_WIDTH * 2.0)
		draw_polyline(points, Color(data.color.lightened(0.5), 0.9), TRAIL_WIDTH * 0.5)
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Lines and circles that warn about the next move. Drawn under the body.
func _draw_warnings(r: float) -> void:
	if data.behavior == EnemyData.Behavior.DASH and _dash_state == DashState.WINDUP:
		var fill: float = 1.0 - clampf(_dash_timer / maxf(data.dash_windup, 0.001), 0.0, 1.0)
		var warn: Color = data.color
		warn.a = 0.15 + 0.45 * fill
		# Rotation is locked on the charge direction: forward is +x.
		draw_line(Vector2(r, 0.0), Vector2(data.dash_distance, 0.0), warn, r * 1.6)
	if data.aim_line and _is_charging:
		var line: Color = data.projectile_color
		line.a = 0.7
		var length: float = data.beam_length if data.has_beam() else data.fire_range
		draw_line(Vector2(r, 0.0), Vector2(length, 0.0), line, 1.5)
	if _is_blink_marked:
		var local: Vector2 = (_blink_destination - global_position).rotated(-rotation)
		draw_arc(local, r * 1.6, 0.0, TAU, 24, data.color, 2.5)
		draw_circle(local, r * 0.5, Color(data.color, 0.4))
		draw_circle(Vector2.ZERO, r * 1.3, Color(data.color, 0.25))
	if _heal_flash > 0.0:
		var heal_color := Color(0.4, 1.0, 0.6, 0.6 * _heal_flash / HEAL_FLASH_TIME)
		draw_arc(Vector2.ZERO, data.heal_radius, 0.0, TAU, 48, heal_color, 3.0)


func _on_contact(other: Node2D) -> void:
	if not is_active or _is_ghost:
		return
	if other.has_method(&"take_damage"):
		other.call(&"take_damage", get_scaled_damage(_contact_damage))
	if affix != null and affix.kamikaze:
		_release_burst(affix.kamikaze_burst_count)  # Explodes on impact.
	_die(false)


func _die(killed_by_player: bool) -> void:
	if killed_by_player:
		var count: int = data.death_burst_count
		if affix != null:
			count += affix.death_burst_bonus
			if affix.kamikaze:
				count += affix.kamikaze_burst_count
		_release_burst(count)
	_set_active(false)
	died.emit(self, killed_by_player)


## Bullets in a ring around it (death bursts, kamikaze explosions).
func _release_burst(count: int) -> void:
	if count <= 0 or _projectiles == null:
		return
	var start: float = randf() * TAU
	for i: int in count:
		_shoot(Vector2.from_angle(start + TAU * float(i) / float(count)), data.death_burst_speed)


func _set_active(value: bool) -> void:
	is_active = value
	visible = value
	set_physics_process(value)
	# Deferred: shapes cannot change during a physics callback.
	_collision.set_deferred(&"disabled", not value)
	if value:
		set_deferred(&"collision_layer", ENEMY_LAYER)
		return
	_is_ghost = false
	_hit_flash = 0.0
	modulate = Color.WHITE
	if _partner != null:
		_unlink()
	_linkers.erase(self)
	if _well_id >= 0:
		GravityField.remove_well(_well_id)
		_well_id = -1


## Player damage can be decimal (1.25): health stays whole and the fraction
## carries over to the next hit, so 4 hits of 1.25 remove exactly 5.
func _whole_damage(raw_amount: float) -> int:
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	return whole


## Jammers lock a random card; siphons drain energy. Both only work near the ship.
func _tick_card_attacks(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	var hand: CardHand = get_tree().get_first_node_in_group(&"card_hand") as CardHand
	if hand == null:
		return
	var distance: float = global_position.distance_to(_target.global_position)
	if data.drains_energy() and distance <= data.drain_range:
		hand.add_energy(-data.drain_rate * delta)
	if data.jams_cards():
		_jam_timer -= delta
		if _jam_timer <= 0.0 and distance <= data.jam_range:
			_jam_timer = data.jam_interval
			var free: Array[int] = []
			for slot: int in hand.hand_size:
				if slot < hand.hand.size() and hand.hand[slot] != null and not hand.is_slot_jammed(slot):
					free.append(slot)
			if not free.is_empty():
				hand.jam_slot(free[randi() % free.size()], data.jam_seconds)
		elif _jam_timer <= 0.0:
			_jam_timer = 0.2
