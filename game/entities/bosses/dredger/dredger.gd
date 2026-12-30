class_name Dredger
extends StagedBoss
## Draga Carroñera. Suction: cones that drag the ship and the scrap in; every
## piece that arrives is shield, so shoot the scrap or the open hatch (double damage).

var shield: int = 0
var suction_left: float = 0.0
var scraps: Array[BossPart] = []

## Directions of the cones that suck now or are about to.
var _cones: Array[Vector2] = []


func dredger_data() -> DredgerData:
	return data as DredgerData


func is_sucking() -> bool:
	return suction_left > 0.0


func get_scraps() -> Array[BossPart]:
	return scraps.filter(func(part: BossPart) -> bool: return part.is_active)


func _build() -> void:
	super()
	for i: int in dredger_data().scraps * 2:
		var part: BossPart = new_part(17.0, 0, _on_scrap_hit)
		part.top_level = true
		scraps.append(part)


func _on_scrap_hit(part: BossPart, amount: int) -> void:
	part.health -= amount
	if part.health <= 0 and part.is_active:
		part.set_active(false)
		NeonFx.explosion(part.global_position, data.color, 18.0)


func _on_body_hit(_part: BossPart, amount: int) -> void:
	var left: int = roundi(float(amount) * (dredger_data().open_damage if is_sucking() else 1.0))
	var blocked: int = mini(shield, left)
	shield -= blocked
	apply_damage(left - blocked)


func _next_attack() -> float:
	if phase >= 1 and attacks % 2 == 0:
		return _shotgun()
	return _suction()


func _suction() -> float:
	var stats: DredgerData = dredger_data()
	var way: Vector2 = to_ship()
	_cones.clear()
	if is_last_phase():
		_cones.append(way.rotated(0.75))
		_cones.append(way.rotated(-0.75))
	else:
		_cones.append(way)
	face(way)
	for cone: Vector2 in _cones:
		get_telegraph().warn_cone(global_position, cone, stats.suction_degrees, stats.suction_reach, stats.suction_windup, data.color)
	Sfx.play_at(&"dredger_suction", global_position)
	after(stats.suction_windup, func() -> void:
		suction_left = stats.suction_time
		_throw_scrap())
	return stats.suction_windup + stats.suction_time


## Scrap appears at the far end of the cones.
func _throw_scrap() -> void:
	var stats: DredgerData = dredger_data()
	for i: int in stats.scraps:
		var free: Array[BossPart] = scraps.filter(func(part: BossPart) -> bool: return not part.is_active)
		if free.is_empty():
			return
		var way: Vector2 = _cones[i % _cones.size()].rotated(deg_to_rad(stats.suction_degrees) * randf_range(-0.4, 0.4))
		free[0].global_position = clamp_to_arena(global_position + way * stats.suction_reach * randf_range(0.65, 0.95), 30.0)
		free[0].health = stats.scrap_health
		free[0].set_active(true)


func _shotgun() -> float:
	var stats: DredgerData = dredger_data()
	var way: Vector2 = to_ship()
	face(way)
	charging = true
	get_telegraph().warn_cone(global_position, way, stats.fan_degrees, 420.0, 0.75, data.color)
	for volley: int in 1 + phase:
		after(0.75 + float(volley) * 0.4, func() -> void:
			charging = false
			fire_fan(global_position + way * staged().body_radius, way, stats.fan_bullets - volley % 2, stats.fan_degrees))
	return 0.75 + float(1 + phase) * 0.4


func _fight(delta: float) -> void:
	super(delta)
	suction_left -= delta
	if not is_fighting:
		return
	var stats: DredgerData = dredger_data()
	for scrap: BossPart in get_scraps():
		if is_sucking():
			scrap.global_position = scrap.global_position.move_toward(global_position, stats.scrap_speed * delta)
		scrap.rotation += delta * 2.5
		if is_sucking() and scrap.global_position.distance_to(global_position) < stats.body_radius * 0.7:
			scrap.set_active(false)
			shield = mini(stats.max_shield, shield + stats.scrap_shield)
			NeonFx.ring(global_position, data.color, stats.body_radius + 14.0)
	if is_sucking() and in_suction(ship_position()):
		push_ship(ship_position().direction_to(global_position) * stats.suction_pull * delta)


func in_suction(point: Vector2) -> bool:
	var away: Vector2 = point - global_position
	return away.length() <= dredger_data().suction_reach and _cones.any(func(cone: Vector2) -> bool:
		return absf(cone.angle_to(away)) <= deg_to_rad(dredger_data().suction_degrees) * 0.5)


func _move(delta: float) -> void:
	if not is_sucking():
		super(delta)


func _on_defeated() -> void:
	suction_left = 0.0
	super()


func _draw_under() -> void:
	if not is_sucking():
		return
	var stats: DredgerData = dredger_data()
	var half: float = deg_to_rad(stats.suction_degrees) * 0.5
	for cone: Vector2 in _cones:
		var points := PackedVector2Array([Vector2.ZERO])
		for i: int in 13:
			points.append(cone.rotated(lerpf(-half, half, float(i) / 12.0)) * stats.suction_reach)
		draw_colored_polygon(points, Color(data.color, 0.09))
		# Arcs that run inward: it pulls.
		for i: int in 5:
			var t: float = fposmod(float(i) / 5.0 - age * 0.8, 1.0)
			draw_arc(Vector2.ZERO, maxf(t * stats.suction_reach, 10.0), cone.angle() - half, cone.angle() + half, 20, Color(1.0, 0.75, 0.6, 0.5 * (1.0 - t)), 4.0)


func _draw_over() -> void:
	if shield > 0:
		var share: float = float(shield) / float(maxi(1, dredger_data().max_shield))
		draw_arc(Vector2.ZERO, body.radius + 20.0, -PI * 0.5, -PI * 0.5 + TAU * share, 48, Color(0.75, 0.8, 0.86, 0.9), 7.0)
	for scrap: BossPart in get_scraps():
		draw_set_transform(scrap.global_position - global_position, scrap.rotation)
		draw_rect(Rect2(-16.0, -11.0, 32.0, 22.0), Color(0.06, 0.05, 0.05))
		draw_rect(Rect2(-13.0, -8.0, 26.0, 16.0), Color.WHITE if scrap.is_flashing() else Color(0.55, 0.4, 0.3))
		draw_rect(Rect2(-13.0, -8.0, 26.0, 4.0), Color(0.78, 0.6, 0.45))
		draw_rect(Rect2(2.0, -2.0, 6.0, 6.0), Color(0.2, 0.15, 0.13))
		draw_set_transform(Vector2.ZERO)
