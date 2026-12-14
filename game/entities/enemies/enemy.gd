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

const BLOB_POINTS: int = 10
const ROUND_POINTS: int = 12
const MIN_MOVE_SQUARED: float = 0.0001
const HEAL_FLASH_TIME: float = 0.35
const BLINK_RECOVER: float = 0.35
## Mines pulse faster during their last seconds.
const MINE_WARN_TIME: float = 2.0

var data: EnemyData
var health: int = 0
## Health when it appeared (after the floor's health multiplier).
var max_health: int = 0
var shield: int = 0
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
var _life_left: float = 0.0
var _shape: CircleShape2D = CircleShape2D.new()
var _polygon: PackedVector2Array = PackedVector2Array()

@onready var _collision: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_collision.shape = _shape
	body_entered.connect(_on_contact)
	if not is_active:
		_set_active(false)


## Called by the spawner when taking the enemy out of the pool.
## `projectiles` is where it fires; without it it never shoots.
## `health_scale`, `speed_scale` and `damage_scale` come from the floor (later floors are tougher).
func activate(enemy_data: EnemyData, target: Node2D, spawn_position: Vector2,
		projectiles: EnemyProjectilePool = null, health_scale: float = 1.0, speed_scale: float = 1.0,
		damage_scale: float = 1.0) -> void:
	if data != enemy_data:
		data = enemy_data
		_shape.radius = data.radius
		_build_polygon()
	max_health = maxi(1, ceili(float(data.max_health) * health_scale))
	health = max_health
	shield = data.shield_max
	_base_speed_scale = speed_scale
	_speed_scale = speed_scale
	_damage_scale = damage_scale
	is_marked = false
	_target = target
	_projectiles = projectiles
	global_position = spawn_position
	_age = randf() * 10.0  # Desyncs the weave of a squad.
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	# First shot after a random part of the interval (plus the windup), so a
	# squad of turrets does not fire in unison.
	_fire_cooldown = data.fire_windup + randf_range(0.5, 1.0) * data.fire_interval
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
	_life_left = data.lifetime
	if is_instance_valid(target):
		var offset: Vector2 = spawn_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = offset.length()
		rotation = (-offset).angle()
		_aim = (-offset).normalized() if offset != Vector2.ZERO else Vector2.RIGHT
	queue_redraw()
	_set_active(true)


func take_damage(amount: int) -> void:
	if not is_active or amount <= 0:
		return
	if data.shield_max > 0:
		var absorbed: int = mini(shield, amount)
		shield -= absorbed
		amount -= absorbed
		_shield_wait = data.shield_regen_delay
		_shield_progress = 0.0
		queue_redraw()
	if amount <= 0:
		return
	health -= amount
	if health <= 0:
		_die(true)


## Multiplies current and max health (at least 1). Floor effects use it right
## after the enemy appears.
func scale_health(factor: float) -> void:
	max_health = maxi(1, ceili(float(max_health) * factor))
	health = mini(max_health, maxi(1, ceili(float(health) * factor)))


## Temporary slow or haste on top of the floor's speed (1 = normal).
func set_speed_factor(factor: float) -> void:
	_speed_scale = _base_speed_scale * factor


## New target to chase, orbit or shoot (events: the core, back to the ship).
func set_target(target: Node2D) -> void:
	_target = target
	if is_instance_valid(target):
		var offset: Vector2 = global_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = maxf(offset.length(), data.radius * 4.0) if data != null else offset.length()


## Stretches the wait before the first shot (2 = twice as long).
func delay_first_shot(factor: float) -> void:
	_fire_cooldown *= factor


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
	if not is_instance_valid(_target):
		return
	_age += delta
	match data.behavior:
		EnemyData.Behavior.CHASE:
			_chase(delta)
		EnemyData.Behavior.ORBIT:
			_orbit(delta)
		EnemyData.Behavior.RANGED:
			_hold_range(delta)
			_update_fire(delta)
		EnemyData.Behavior.DASH:
			_dash(delta)
		EnemyData.Behavior.BLINK:
			_blink(delta)
	if GravityField.well_count > 0:
		global_position += GravityField.pull_at(global_position) * delta
		if GravityField.is_swallowed(global_position):
			destroy()
			return
	_update_abilities(delta)


func _chase(delta: float) -> void:
	var direction: Vector2 = global_position.direction_to(_target.global_position)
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
		_aim = global_position.direction_to(_target.global_position)
	_set_charging(charging)
	if _fire_cooldown <= 0.0:
		_fire()
		_fire_cooldown += data.fire_interval
		_set_charging(false)


func _fire() -> void:
	var count: int = data.burst_count
	if data.ring_pattern:
		for i: int in count:
			_shoot(Vector2.from_angle(_spin_angle + TAU * float(i) / float(count)), data.projectile_speed)
		_spin_angle = wrapf(_spin_angle + deg_to_rad(data.spin_degrees_per_shot), 0.0, TAU)
		return
	var aim: Vector2 = _aim if data.aim_line else global_position.direction_to(_target.global_position)
	var spread: float = deg_to_rad(data.burst_spread_degrees)
	for i: int in count:
		var t: float = 0.0 if count == 1 else float(i) / float(count - 1) - 0.5
		_shoot(aim.rotated(t * spread), data.projectile_speed)


## `base` damage times the floor multiplier, rounded; never below 1 if `base` hurts.
func get_scaled_damage(base: int) -> int:
	if base <= 0:
		return 0
	return maxi(1, roundi(float(base) * _damage_scale))


func _shoot(direction: Vector2, speed: float) -> void:
	_projectiles.fire(global_position + direction * data.radius, direction, speed,
			get_scaled_damage(data.projectile_damage), data.projectile_lifetime, data.projectile_color)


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
				queue_redraw()
		DashState.WINDUP:
			_dash_timer -= delta
			queue_redraw()  # The line fills up as the charge gets closer.
			if _dash_timer <= 0.0:
				_dash_state = DashState.DASH
				_dash_left = data.dash_distance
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
			rotation = global_position.direction_to(_target.global_position).angle()
			_is_blink_marked = false
			_blink_timer = data.blink_interval
			queue_redraw()
		return
	if _blink_timer <= data.blink_windup:
		var away: Vector2 = Vector2.from_angle(randf() * TAU) * data.blink_distance
		_blink_destination = _clamp_to_bounds(_target.global_position + away)
		_is_blink_marked = true
		queue_redraw()
		return
	if data.blink_interval - _blink_timer > BLINK_RECOVER:
		_chase(delta)


func _update_abilities(delta: float) -> void:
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
	if data.heals():
		_heal_timer -= delta
		if _heal_timer <= 0.0:
			_heal_timer += data.heal_interval
			_heal_flash = HEAL_FLASH_TIME
			heal_requested.emit(self, global_position, data.heal_radius, data.heal_amount)
		if _heal_flash > 0.0:
			_heal_flash -= delta
			queue_redraw()
	if data.lifetime > 0.0:
		_life_left -= delta
		if _life_left <= MINE_WARN_TIME or data.look == EnemyData.Look.MINE:
			queue_redraw()
		if _life_left <= 0.0:
			_die(false)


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
	var r: float = data.radius
	_draw_warnings(r)
	var body_color: Color = data.color
	if data.lifetime > 0.0 and _life_left <= MINE_WARN_TIME:
		body_color.a = 0.35 + 0.65 * absf(sin(_age * 12.0))  # About to vanish.
	draw_colored_polygon(_polygon, body_color)
	match data.look:
		EnemyData.Look.TURRET:
			var barrel: float = r * (2.2 if data.aim_line else 1.4)
			draw_rect(Rect2(Vector2(0.0, -r * 0.18), Vector2(barrel, r * 0.36)), data.color)
			draw_circle(Vector2.ZERO, r * 0.35, Color.WHITE if _is_charging else data.color.darkened(0.5))
			if _is_charging:
				draw_arc(Vector2.ZERO, r * 1.35, 0.0, TAU, 24, data.projectile_color, 2.0)
		EnemyData.Look.BOMB:
			draw_circle(Vector2.ZERO, r * 0.45, data.projectile_color)
		EnemyData.Look.MINE:
			var pulse: float = 0.5 + 0.5 * sin(_age * (14.0 if _life_left <= MINE_WARN_TIME else 5.0))
			draw_circle(Vector2.ZERO, r * 0.4, data.color.lerp(Color.WHITE, pulse))
		EnemyData.Look.CARRIER:
			draw_rect(Rect2(Vector2(-r * 0.5, -r * 0.3), Vector2(r, r * 0.6)), data.color.darkened(0.6))
		EnemyData.Look.MEDIC:
			draw_circle(Vector2.ZERO, r * 0.25, Color.WHITE)
	if is_marked:
		draw_arc(Vector2.ZERO, r * 1.8, 0.0, TAU, 24, Color(1.0, 0.85, 0.2), 3.0)
		draw_circle(Vector2.ZERO, r * 0.3, Color(1.0, 0.85, 0.2))
	if data.shield_max > 0 and shield > 0:
		var fraction: float = float(shield) / float(data.shield_max)
		draw_arc(Vector2.ZERO, r * 1.45, 0.0, TAU, 28, Color(0.5, 0.85, 1.0, 0.35 + 0.55 * fraction), 1.5 + 3.0 * fraction)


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
		draw_line(Vector2(r, 0.0), Vector2(data.fire_range, 0.0), line, 1.5)
	if _is_blink_marked:
		var local: Vector2 = (_blink_destination - global_position).rotated(-rotation)
		draw_arc(local, r * 1.6, 0.0, TAU, 24, data.color, 2.5)
		draw_circle(local, r * 0.5, Color(data.color, 0.4))
		draw_circle(Vector2.ZERO, r * 1.3, Color(data.color, 0.25))
	if _heal_flash > 0.0:
		var heal_color := Color(0.4, 1.0, 0.6, 0.6 * _heal_flash / HEAL_FLASH_TIME)
		draw_arc(Vector2.ZERO, data.heal_radius, 0.0, TAU, 48, heal_color, 3.0)


func _build_polygon() -> void:
	# Placeholder art sized to the radius, facing right (forward).
	var r: float = data.radius
	_polygon = PackedVector2Array()
	match data.look:
		EnemyData.Look.DIAMOND:
			_polygon = PackedVector2Array([Vector2(r, 0), Vector2(0, r), Vector2(-r, 0), Vector2(0, -r)])
		EnemyData.Look.BLOB:
			for i: int in BLOB_POINTS:
				var angle: float = TAU * float(i) / float(BLOB_POINTS)
				_polygon.append(Vector2(cos(angle) * r * 1.2, sin(angle) * r * 0.8))
		EnemyData.Look.TURRET:
			_polygon = _regular(6, r)
		EnemyData.Look.RAM:
			_polygon = PackedVector2Array([Vector2(r * 1.2, 0), Vector2(-r, r), Vector2(-r * 0.35, 0), Vector2(-r, -r)])
		EnemyData.Look.BOMB:
			_polygon = _regular(ROUND_POINTS, r)
		EnemyData.Look.MINE:
			for i: int in 16:
				_polygon.append(Vector2.from_angle(TAU * float(i) / 16.0) * (r if i % 2 == 0 else r * 0.55))
		EnemyData.Look.CARRIER:
			_polygon = _regular(8, r)
		EnemyData.Look.MEDIC:
			var a: float = r * 0.35
			_polygon = PackedVector2Array([
				Vector2(a, -r), Vector2(a, -a), Vector2(r, -a), Vector2(r, a), Vector2(a, a), Vector2(a, r),
				Vector2(-a, r), Vector2(-a, a), Vector2(-r, a), Vector2(-r, -a), Vector2(-a, -a), Vector2(-a, -r),
			])
		_:
			_polygon = PackedVector2Array([Vector2(r, 0), Vector2(-r * 0.8, r * 0.8), Vector2(-r * 0.8, -r * 0.8)])


func _regular(sides: int, r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in sides:
		points.append(Vector2.from_angle(TAU * float(i) / float(sides)) * r)
	return points


func _on_contact(other: Node2D) -> void:
	if not is_active:
		return
	if other.has_method(&"take_damage"):
		other.call(&"take_damage", get_scaled_damage(data.contact_damage))
	_die(false)


func _die(killed_by_player: bool) -> void:
	if killed_by_player and data.death_burst_count > 0 and _projectiles != null:
		var count: int = data.death_burst_count
		var start: float = randf() * TAU
		for i: int in count:
			_shoot(Vector2.from_angle(start + TAU * float(i) / float(count)), data.death_burst_speed)
	_set_active(false)
	died.emit(self, killed_by_player)


func _set_active(value: bool) -> void:
	is_active = value
	visible = value
	set_physics_process(value)
	# Deferred: shapes cannot change during a physics callback.
	_collision.set_deferred(&"disabled", not value)
