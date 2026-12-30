class_name Fortress
extends Boss
## Fortaleza torreta. A fixed station: a shielded core and a ring of turrets
## that turns slowly. Attacks alternate between aimed fans (each turret shows
## its cone first) and a spinning spiral (the station glows first). Destroying
## every turret drops the shield and the exposed core fires on its own.
## Each phase (by total health) speeds every attack up.

enum Attack { PAUSE, FAN_WINDUP, SPIRAL_WINDUP, SPIRAL }

const FAN_WARNING_LENGTH: float = 520.0
const SPOKE_WIDTH: float = 6.0
const CROSS_BEAMS: int = 4
const CROSS_LENGTH: float = 1700.0
const CROSS_WIDTH: float = 64.0

var attack: Attack = Attack.PAUSE

var _core: FortressTurret
var _turrets: Array[FortressTurret] = []
var _spin: float = 0.0
var _attack_left: float = 0.0
var _next_is_spiral: bool = false
var _volleys_left: int = 0
var _fire_left: float = 0.0
var _fan_directions: Array[Vector2] = []
var _fan_attackers: Array[FortressTurret] = []


func fortress_data() -> FortressData:
	return data as FortressData


func get_core() -> FortressTurret:
	return _core


func get_alive_turrets() -> Array[FortressTurret]:
	var result: Array[FortressTurret] = []
	for turret: FortressTurret in _turrets:
		if turret.is_active:
			result.append(turret)
	return result


func is_core_exposed() -> bool:
	return _core != null and not _core.shielded


func _get_max_health() -> int:
	var stats: FortressData = fortress_data()
	return stats.core_health + stats.turret_health * stats.turret_count


## The station's health is the sum of its parts: each one grows, then they add up.
func _scale_parts(multiplier: float) -> int:
	var total: int = 0
	for part: FortressTurret in [_core] + _turrets:
		part.health = maxi(1, roundi(float(part.health) * multiplier))
		total += part.health
	return total


func _get_intro_radius() -> float:
	var stats: FortressData = fortress_data()
	return stats.turret_distance + stats.turret_radius


func _build() -> void:
	var stats: FortressData = fortress_data()
	_core = _new_part(&"Core", stats.core_radius, stats.core_health)
	_core.is_core = true
	for i: int in stats.turret_count:
		_turrets.append(_new_part(&"Turret%d" % i, stats.turret_radius, stats.turret_health))
	_place_turrets()


func _new_part(part_name: StringName, part_radius: float, part_health: int) -> FortressTurret:
	var part := FortressTurret.new()
	part.name = part_name
	part.radius = part_radius
	part.health = part_health
	part.color = data.color
	part.contact_damage = data.contact_damage
	part.hit.connect(_on_part_hit)
	add_child(part)
	return part


func _on_fight_started() -> void:
	_core.shielded = true
	_core.set_active(true)
	for turret: FortressTurret in _turrets:
		turret.set_active(true)
	_start_pause()


func _fight(delta: float) -> void:
	var stats: FortressData = fortress_data()
	var tempo: float = get_tempo()
	match attack:
		Attack.PAUSE:
			_spin += stats.spin_speed * tempo * delta
			_aim_at_target(delta)
			_attack_left -= delta
			if _attack_left <= 0.0:
				if _next_is_spiral:
					_start_spiral_windup()
				else:
					_volleys_left = stats.fan_volleys
					_start_fan_windup()
		Attack.FAN_WINDUP:
			_attack_left -= delta
			if _attack_left <= 0.0:
				_fire_fans()
				_volleys_left -= 1
				if _volleys_left > 0:
					_start_fan_windup()
				else:
					_next_is_spiral = true
					_start_pause()
		Attack.SPIRAL_WINDUP:
			_spin += stats.spin_speed * tempo * delta
			_attack_left -= delta
			if _attack_left <= 0.0:
				attack = Attack.SPIRAL
				_attack_left = stats.spiral_duration
				_fire_left = 0.0
		Attack.SPIRAL:
			_spin += stats.spiral_spin_speed * tempo * delta
			_fire_left -= delta
			while _fire_left <= 0.0:
				_fire_spiral()
				_fire_left += stats.spiral_fire_interval / tempo
			_attack_left -= delta
			if _attack_left <= 0.0:
				_set_charging(false)
				_next_is_spiral = false
				_start_pause()
	_place_turrets()
	queue_redraw()


func _start_pause() -> void:
	attack = Attack.PAUSE
	_attack_left = fortress_data().attack_pause / get_tempo()


## Locks one aim per attacker and shows its cone.
func _start_fan_windup() -> void:
	var stats: FortressData = fortress_data()
	attack = Attack.FAN_WINDUP
	_attack_left = stats.fan_windup / sqrt(get_tempo())
	_fan_directions.clear()
	_fan_attackers.clear()
	var spread: float = _get_fan_spread()
	for attacker: FortressTurret in _get_attackers():
		var direction: Vector2 = attacker.global_position.direction_to(get_target().global_position)
		_fan_directions.append(direction)
		_fan_attackers.append(attacker)
		attacker.aim_angle = direction.angle()
		get_telegraph().warn_cone(attacker.global_position, direction, spread, FAN_WARNING_LENGTH, _attack_left, data.projectile_color)
	_set_charging(true)


func _fire_fans() -> void:
	var count: int = _get_fan_count()
	for i: int in _fan_attackers.size():
		var attacker: FortressTurret = _fan_attackers[i]
		if not attacker.is_active:
			continue  # Destroyed while charging: that fan never comes.
		fire_fan(attacker.global_position + _fan_directions[i] * attacker.radius, _fan_directions[i], count, _get_fan_spread())
	_set_charging(false)


func _start_spiral_windup() -> void:
	var stats: FortressData = fortress_data()
	attack = Attack.SPIRAL_WINDUP
	_attack_left = stats.spiral_windup / sqrt(get_tempo())
	get_telegraph().warn_circle(global_position, stats.turret_distance + stats.turret_radius * 3.0, _attack_left, data.projectile_color)
	_set_charging(true)


## One bullet per arm, straight out from the center of the station.
func _fire_spiral() -> void:
	var stats: FortressData = fortress_data()
	var turrets: Array[FortressTurret] = get_alive_turrets()
	if turrets.is_empty():
		for arm: int in stats.core_spiral_arms:
			var direction := Vector2.from_angle(_spin + TAU * float(arm) / float(stats.core_spiral_arms))
			_core.aim_angle = direction.angle()
			fire_bullet(global_position + direction * _core.radius, direction)
		return
	for turret: FortressTurret in turrets:
		var direction: Vector2 = global_position.direction_to(turret.global_position)
		turret.aim_angle = direction.angle()
		fire_bullet(turret.global_position + direction * turret.radius, direction)


func _on_part_hit(part: BossPart, amount: int) -> void:
	var turret: FortressTurret = part as FortressTurret
	if not is_fighting or not turret.is_active:
		return
	var dealt: int = mini(amount, turret.health)
	turret.health -= dealt
	if turret.health <= 0:
		turret.charging = false
		turret.set_active(false)
		if turret != _core and get_alive_turrets().is_empty():
			_expose_core()
	apply_damage(dealt)


func _expose_core() -> void:
	_core.shielded = false
	get_telegraph().warn_circle(global_position, _core.radius * 3.0, 0.4, Color.WHITE)


## Threat 5, "Cruz de láseres": four beams from the core, one of them at the
## ship, and then four more through the gaps.
func _threat_attack() -> void:
	var aim: float = (get_target().global_position - global_position).angle()
	for beam: int in CROSS_BEAMS * 2:
		var second: bool = beam >= CROSS_BEAMS
		var angle: float = aim + TAU * (float(beam % CROSS_BEAMS) + (0.5 if second else 0.0)) / float(CROSS_BEAMS)
		get_hazards().add_beam(global_position, global_position + Vector2.from_angle(angle) * CROSS_LENGTH,
				CROSS_WIDTH, 1.9 if second else 1.1, Balance.HULL_UNIT, data.projectile_color)


func _on_defeated() -> void:
	_core.set_active(false)
	for turret: FortressTurret in _turrets:
		turret.set_active(false)


func _get_attackers() -> Array[FortressTurret]:
	var turrets: Array[FortressTurret] = get_alive_turrets()
	if turrets.is_empty() and _core.is_active:
		turrets.append(_core)
	return turrets


func _get_fan_count() -> int:
	var stats: FortressData = fortress_data()
	var base: int = stats.core_fan_count if get_alive_turrets().is_empty() else stats.fan_count
	return base + stats.fan_count_per_phase * phase


func _get_fan_spread() -> float:
	var stats: FortressData = fortress_data()
	# The lone core covers a wider arc.
	return stats.fan_spread_degrees * (1.8 if get_alive_turrets().is_empty() else 1.0)


func _aim_at_target(delta: float) -> void:
	var target: Node2D = get_target()
	for attacker: FortressTurret in _get_attackers():
		var wanted: float = (target.global_position - attacker.global_position).angle()
		attacker.aim_angle = lerp_angle(attacker.aim_angle, wanted, minf(1.0, 6.0 * delta))


func _set_charging(value: bool) -> void:
	_core.charging = value and is_core_exposed()
	for turret: FortressTurret in _turrets:
		turret.charging = value and turret.is_active


func _place_turrets() -> void:
	var stats: FortressData = fortress_data()
	for i: int in _turrets.size():
		var angle: float = _spin + TAU * float(i) / float(_turrets.size())
		_turrets[i].position = Vector2.from_angle(angle) * stats.turret_distance


func _draw() -> void:
	if _core != null and not is_defeated:
		var stats: FortressData = fortress_data()
		var track: Color = Color(data.color, 0.25)
		draw_arc(Vector2.ZERO, stats.turret_distance, 0.0, TAU, 64, track, 2.0)
		for turret: FortressTurret in _turrets:
			if turret.is_active:
				draw_line(Vector2.ZERO, turret.position, Color(data.color, 0.2), SPOKE_WIDTH * 2.0)
				draw_line(Vector2.ZERO, turret.position, ShipArt.glow(Color(data.color, 0.8), self, 0.65), SPOKE_WIDTH * 0.4)
	super()
