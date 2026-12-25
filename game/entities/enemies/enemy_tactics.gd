class_name EnemyTactics
extends RefCounted
## Mechanics of the enemies of issue 211: the boarder's hook, broadsides, bouncing and
## drifting, cover that stops bullets, welding wrecks back to life, growing with scrap, the alarm
## buoy's spotlight, patrols in formation and the zones and walls of the Order.
## State lives here, one object per Enemy (`e`); each mechanic only runs if its data turns it on.

enum HookState { IDLE, AIM, FLY, DRAG }

## The hook locks its line this long before it flies.
const HOOK_LOCK_TIME: float = 0.25
const HOOK_TIP_RADIUS: float = 9.0
const WRECK_LIFE_FRAMES: int = 480
const MAX_WRECKS: int = 8
## How close a salvager gets to the wreck it welds.
const WELD_DISTANCE: float = 90.0
const FORMATION_SEARCH: float = 700.0
## Wingmen move this much faster than the leader, to keep their place.
const WINGMAN_CATCH_UP: float = 1.9
## Warning before the volley that an alarm orders.
const ALERT_WINDUP: float = 0.45
const ALARM_FLASH_TIME: float = 0.8
## Growth per piece of scrap (share of its first max health) and fan between its guns.
const SCRAP_HEALTH: float = 0.35
const SCRAP_FAN_DEGREES: float = 11.0

## Active enemies that stop bullets of both sides (EnemyProjectile reads it).
static var blockers: Array[Enemy] = []
## Active enemies that grow when others die near them.
static var absorbers: Array[Enemy] = []
static var _patrols: Array[Enemy] = []
## Enemies the player destroyed lately and nobody has claimed: {data, affix, position, frame}.
static var wrecks: Array[Dictionary] = []

## The enemy this belongs to.
var e: Enemy
var hook_state: HookState = HookState.IDLE
var hook_length: float = 0.0
var hook_aim: Vector2 = Vector2.RIGHT
## Rebuilt by a salvager: it leaves no wreck, so nobody comes back twice.
var is_revived: bool = false
## Scrap pieces it wears (assemblers).
var scrap_level: int = 0
var leader: Enemy
var wingmen: Array[Enemy] = []
## Patrol whose leader died: each one flies and shoots on its own.
var is_scattered: bool = false
## Wreck it is welding, or empty.
var wreck: Dictionary = {}

var _timer: float = 0.0
var _zone_timer: float = 0.0
var _weld_time: float = 0.0
var _bounces: int = 0
var _spin: float = 0.0
var _slot_side: float = 1.0
var _alert_left: float = 0.0
var _alarm_wait: float = 0.0
var _alarm_flash: float = 0.0
var _scrap_health: int = 0


func _init(enemy: Enemy) -> void:
	e = enemy


## Called when the enemy enters play, after its data is set.
func reset() -> void:
	var data: EnemyData = e.data
	hook_state = HookState.IDLE
	hook_length = 0.0
	is_revived = false
	scrap_level = 0
	leader = null
	wingmen.clear()
	is_scattered = false
	wreck = {}
	_timer = randf_range(0.4, 0.8) * data.hook_interval
	_zone_timer = randf_range(0.3, 0.6) * data.zone_interval
	_weld_time = 0.0
	_bounces = 0
	_spin = randf() * TAU
	_alert_left = 0.0
	_alarm_wait = 0.0
	_alarm_flash = 0.0
	_scrap_health = roundi(float(e.max_health) * SCRAP_HEALTH)
	if data.blocks_bullets:
		blockers.append(e)
	if data.scrap_radius > 0.0:
		absorbers.append(e)
	if data.formation_size > 1:
		_patrols.append(e)


## Called when the enemy leaves play (dead or removed).
func release() -> void:
	blockers.erase(e)
	absorbers.erase(e)
	_patrols.erase(e)
	if leader != null:
		leader._tactics.wingmen.erase(e)
		leader = null
	for wingman: Enemy in wingmen:
		wingman._tactics._scatter()
	wingmen.clear()
	wreck = {}
	hook_state = HookState.IDLE


# --- Movement -----------------------------------------------------------------

## True if a mechanic moved the enemy this frame, instead of its behavior.
func move(delta: float) -> bool:
	if hook_state != HookState.IDLE:
		e.rotation = hook_aim.angle()
		return true
	if e.data.formation_size > 1 and _fly_in_formation(delta):
		return true
	if e.data.revive_seconds > 0.0 and _go_weld(delta):
		return true
	return false


## BROADSIDE: sails around the target showing it its side.
func sail(delta: float) -> void:
	var offset: Vector2 = e._target.global_position - e.global_position
	var to_target: Vector2 = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
	var radial: float = clampf((offset.length() - e.data.preferred_distance) / maxf(e.data.distance_tolerance, 1.0), -1.0, 1.0)
	var course: Vector2 = (to_target.orthogonal() * e._strafe_sign + to_target * radial).normalized()
	e._heading = EnemyMovement.turn_towards(e._heading, course, e.data.turn_rate * delta)
	var desired: Vector2 = e.global_position + e._heading * e.data.speed * e._speed_scale * delta
	var clamped: Vector2 = e._movement.clamp_to_bounds(desired)
	if not clamped.is_equal_approx(desired) and e._heading.dot(clamped - e.move_bounds.get_center()) > 0.0:
		e._strafe_sign = -e._strafe_sign
		e._heading = (e.move_bounds.get_center() - clamped).normalized()
	e.global_position = clamped
	e.rotation = e._heading.angle()
	_update_broadside(delta, to_target)


## Charges only while the target is at its side; ahead and behind are safe.
func _update_broadside(delta: float, to_target: Vector2) -> void:
	if e._projectiles == null:
		return
	var windup: float = e.data.fire_windup
	var reach: float = e.data.fire_range
	var abeam: bool = absf(e._heading.dot(to_target)) <= cos(deg_to_rad(90.0 - e.data.broadside_degrees)) \
			and e.global_position.distance_squared_to(e._target.global_position) <= reach * reach
	e._fire_cooldown -= delta * e._fire_boost
	if not abeam:
		e._fire_cooldown = maxf(e._fire_cooldown, windup)
	e._weapons.set_charging(e._fire_cooldown < windup)
	if e._fire_cooldown <= 0.0:
		e._fire_cooldown += e._fire_interval
		e._weapons.set_charging(false)
		fire_broadside()


func fire_broadside() -> void:
	Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
	var forward: Vector2 = Vector2.from_angle(e.rotation)
	var side: Vector2 = forward.orthogonal()
	var count: int = e.data.burst_count
	for i: int in count:
		var along: Vector2 = forward * e.data.burst_line_spacing * (float(i) - float(count - 1) * 0.5)
		e._weapons.shoot(side, e.data.projectile_speed, along)
		e._weapons.shoot(-side, e.data.projectile_speed, along)


## BOUNCE: straight ahead, off the edges of the arena, a bit faster each time.
func bounce(delta: float) -> void:
	if e.data.bounces_then_chase > 0 and _bounces >= e.data.bounces_then_chase:
		e._movement.chase(delta)
		return
	var factor: float = minf(pow(1.0 + e.data.bounce_speed_gain, float(_bounces)), e.data.bounce_max_speed)
	var desired: Vector2 = e.global_position + e._heading * e.data.speed * factor * e._speed_scale * delta
	var clamped: Vector2 = e._movement.clamp_to_bounds(desired)
	if not clamped.is_equal_approx(desired):
		var normal: Vector2 = (clamped - desired).sign()
		if normal.x != 0.0:
			e._heading.x = absf(e._heading.x) * normal.x
		if normal.y != 0.0:
			e._heading.y = absf(e._heading.y) * normal.y
		_bounces += 1
		if e.data.bounce_speed_gain > 0.0:
			Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
			NeonFx.hit(clamped, e.accent_color, e._heading)
	e.global_position = clamped
	_spin += deg_to_rad(e.data.bounce_spin_degrees) * factor * delta
	e.rotation = _spin


## Wingmen keep their place behind the leader and charge with it. False = flies on its own.
func _fly_in_formation(delta: float) -> bool:
	if is_scattered:
		return false
	if leader == null:
		if wingmen.is_empty():
			_find_leader()
		if leader == null:
			return false
	var slot: Vector2 = leader.global_position \
			+ Vector2(-0.8, _slot_side).rotated(leader.rotation) * e.data.formation_spacing
	var reach: float = e.data.speed * WINGMAN_CATCH_UP * e._speed_scale * delta
	e.global_position = e._movement.clamp_to_bounds(e.global_position.move_toward(slot, reach))
	e.rotation = leader.rotation
	e._weapons.set_charging(leader._is_charging)
	return true


func _find_leader() -> void:
	for other: Enemy in _patrols:
		if other == e or other.data != e.data:
			continue
		var plan: EnemyTactics = other._tactics
		if plan.leader != null or plan.is_scattered or plan.wingmen.size() >= e.data.formation_size - 1:
			continue
		if other.global_position.distance_squared_to(e.global_position) > FORMATION_SEARCH * FORMATION_SEARCH:
			continue
		leader = other
		_slot_side = 1.0 if plan.wingmen.is_empty() or plan.wingmen[0]._tactics._slot_side < 0.0 else -1.0
		plan.wingmen.append(e)
		return


## The leader fell: no more volleys together.
func _scatter() -> void:
	leader = null
	is_scattered = true
	e._strafe_sign = _slot_side
	e._fire_cooldown = e.data.fire_windup + randf_range(0.3, 1.0) * e._fire_interval
	e._weapons.set_charging(false)


## The leader shot: its wingmen shoot the same way, so the three bullets fly side by side.
func on_fired(aim: Vector2) -> void:
	for wingman: Enemy in wingmen:
		wingman._weapons.shoot(aim, wingman.data.projectile_speed)


# --- Every frame ----------------------------------------------------------------

func update(delta: float) -> void:
	var data: EnemyData = e.data
	if data.hook_range > 0.0:
		_update_hook(delta)
	if data.search_range > 0.0:
		_update_search(delta)
	if data.zone_interval > 0.0:
		_zone_timer -= delta
		if _zone_timer <= 0.0:
			_zone_timer += data.zone_interval
			_place_zone()
	if _alert_left > 0.0:
		_alert_left -= delta
		e.queue_redraw()
		if _alert_left <= 0.0:
			_shoot_on_alert()


## Any hit that reaches its hull cuts the cable.
func on_damaged() -> void:
	if hook_state == HookState.FLY or hook_state == HookState.DRAG:
		_end_hook()


func _update_hook(delta: float) -> void:
	var data: EnemyData = e.data
	var offset: Vector2 = e._target.global_position - e.global_position
	_timer -= delta
	match hook_state:
		HookState.IDLE:
			if _timer <= 0.0 and offset.length() <= data.hook_range and not _is_target_intangible():
				hook_state = HookState.AIM
				_timer = data.hook_windup
				hook_aim = offset.normalized()
		HookState.AIM:
			if _timer > HOOK_LOCK_TIME:
				hook_aim = offset.normalized()
			if _timer <= 0.0:
				hook_state = HookState.FLY
				hook_length = e._radius
				Sfx.play_variant_at(&"enemy_skill", data.id, e.global_position)
		HookState.FLY:
			var from: Vector2 = e.global_position + hook_aim * hook_length
			hook_length += data.hook_speed * delta
			var tip: Vector2 = e.global_position + hook_aim * hook_length
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(e._target.global_position, from, tip)
			if closest.distance_to(e._target.global_position) <= HOOK_TIP_RADIUS + Enemy.TARGET_RADIUS \
					and not _is_target_intangible():
				hook_state = HookState.DRAG
				_timer = data.hook_seconds
				NeonFx.hit(closest, e.accent_color, hook_aim)
			elif hook_length >= data.hook_range:
				_end_hook()
		HookState.DRAG:
			hook_aim = offset.normalized()
			hook_length = offset.length()
			if _timer <= 0.0 or _is_target_intangible():
				_end_hook()
			elif e._target is CharacterBody2D:
				# With collisions: the cable never drags the ship through a wall.
				(e._target as CharacterBody2D).move_and_collide(-hook_aim * data.hook_drag_speed * delta)
	if hook_state != HookState.IDLE:
		e.queue_redraw()


func _end_hook() -> void:
	hook_state = HookState.IDLE
	_timer = e.data.hook_interval
	e.queue_redraw()


func _is_target_intangible() -> bool:
	return e._target.has_method(&"is_intangible") and bool(e._target.call(&"is_intangible"))


## Global angle of the spotlight.
func search_angle() -> float:
	return e._age * deg_to_rad(e.data.search_spin_degrees)


func _update_search(delta: float) -> void:
	e.queue_redraw()
	_alarm_wait -= delta
	_alarm_flash -= delta
	if _alarm_wait > 0.0 or _is_target_intangible():
		return
	var offset: Vector2 = e._target.global_position - e.global_position
	if offset.length() > e.data.search_range + Enemy.TARGET_RADIUS:
		return
	if absf(angle_difference(offset.angle(), search_angle())) > deg_to_rad(e.data.search_half_degrees):
		return
	_alarm_wait = e.data.search_cooldown
	_alarm_flash = ALARM_FLASH_TIME
	Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
	e.alarm_raised.emit(e)


## An alarm buoy saw the ship: a short warning, then one volley whatever its own rhythm.
func alert() -> void:
	if e.is_active and e.data.fire_range > 0.0 and e.data.burst_count > 0 and not e.data.boosts_allies():
		_alert_left = ALERT_WINDUP


func _shoot_on_alert() -> void:
	if e._projectiles == null or e._beam_left > 0.0 or e.is_ghost():
		return
	if leader != null:
		return  # Its leader is alerted too and shoots for the three.
	e._aim = e._weapons.aim_direction(0.0)
	if e.data.behavior == EnemyData.Behavior.BROADSIDE:
		fire_broadside()
	else:
		e._weapons.fire()


## Order inquisitors: a burning circle under the target, or a wall between both.
func _place_zone() -> void:
	var target: Vector2 = e._target.global_position
	if e.global_position.distance_to(target) > e.data.zone_range:
		return
	Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
	var center: Vector2 = target
	var angle: float = 0.0
	if e.data.zone_kind == EnemyZone.Kind.WALL:
		center = e.global_position.lerp(target, 0.5)
		angle = e.global_position.angle_to_point(target) + PI * 0.5
	e.zone_requested.emit(e, center, angle)


# --- Wrecks and scrap -----------------------------------------------------------

## Something died here: assemblers around grow, and salvagers may bring it back.
static func on_enemy_down(enemy: Enemy, killed_by_player: bool) -> void:
	for other: Enemy in absorbers:
		if other != enemy and other.is_active:
			other._tactics._absorb(enemy.global_position)
	if killed_by_player and enemy.data.revive_seconds <= 0.0 and enemy.data.lifetime <= 0.0 \
			and not enemy._tactics.is_revived and not enemy._mounts.is_mounted():
		if wrecks.size() >= MAX_WRECKS:
			wrecks.pop_front()
		wrecks.append({"data": enemy.data, "affix": enemy.affix, "position": enemy.global_position,
				"frame": Engine.get_physics_frames()})


func _absorb(from: Vector2) -> void:
	var reach: float = e.data.scrap_radius
	if scrap_level >= e.data.scrap_max or from.distance_squared_to(e.global_position) > reach * reach:
		return
	scrap_level += 1
	e.max_health += _scrap_health
	e.health += _scrap_health
	Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
	NeonFx.ring(e.global_position, e.accent_color, e._radius * 2.2)
	e.queue_redraw()


## Flies to a wreck and welds it. False = nothing to weld.
func _go_weld(delta: float) -> bool:
	if wreck.is_empty():
		_claim_wreck()
		if wreck.is_empty():
			return false
	var place: Vector2 = wreck["position"]
	var offset: Vector2 = place - e.global_position
	e.rotation = offset.angle()
	if _weld_time <= 0.0 and offset.length() > WELD_DISTANCE:
		e.global_position = e._movement.clamp_to_bounds(
				e.global_position + offset.normalized() * e.data.speed * 1.5 * e._speed_scale * delta)
		e.queue_redraw()
		return true
	if _weld_time <= 0.0:
		Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
	_weld_time += delta
	e.queue_redraw()
	if _weld_time >= e.data.revive_seconds:
		e.revive_requested.emit(e, wreck)
		wreck = {}
		_weld_time = 0.0
	return true


func _claim_wreck() -> void:
	var now: int = Engine.get_physics_frames()
	var best: int = -1
	var best_distance: float = INF
	for i: int in range(wrecks.size() - 1, -1, -1):
		if now - int(wrecks[i]["frame"]) > WRECK_LIFE_FRAMES:
			wrecks.remove_at(i)
			best -= 1
			continue
		var distance: float = e.global_position.distance_squared_to(wrecks[i]["position"])
		if distance < best_distance:
			best = i
			best_distance = distance
	if best >= 0:
		wreck = wrecks[best]
		wrecks.remove_at(best)
		_weld_time = 0.0


# --- Bullets --------------------------------------------------------------------

## True if a drifting container stops a bullet that travels from `from` to `to`.
static func blocks(from: Vector2, to: Vector2) -> bool:
	for enemy: Enemy in blockers:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
		if closest.distance_squared_to(enemy.global_position) <= enemy._radius * enemy._radius:
			return true
	return false


# --- Drawing --------------------------------------------------------------------

## Under the body, in the enemy's local space.
func draw_under() -> void:
	var data: EnemyData = e.data
	var r: float = e._radius
	if e._tricks.is_armed():
		var pulse: float = 0.5 + 0.5 * sin(e._age * 5.0)
		e.draw_circle(Vector2.ZERO, data.blast_radius, Color(e.accent_color, 0.05))
		e.draw_arc(Vector2.ZERO, data.blast_radius, 0.0, TAU, 40, Color(e.accent_color, 0.25 + 0.15 * pulse), 1.5)
	if data.search_range > 0.0:
		_draw_spotlight()
	if hook_state == HookState.AIM:
		var fill: float = 1.0 - clampf(_timer / maxf(data.hook_windup, 0.001), 0.0, 1.0)
		e.draw_dashed_line(Vector2(r, 0.0), Vector2(data.hook_range, 0.0), Color(e.accent_color, 0.3 + 0.5 * fill), 2.0, 10.0)
	elif hook_state != HookState.IDLE:
		var tip := Vector2(maxf(hook_length, r), 0.0)
		e.draw_line(Vector2(r, 0.0), tip, Color(0.16, 0.11, 0.08), 5.0)
		e.draw_dashed_line(Vector2(r, 0.0), tip, Color(0.85, 0.72, 0.5), 3.0, 6.0)
		for side: float in [-1.0, 1.0]:
			e.draw_line(tip, tip + Vector2(-9.0, 8.0 * side), Color(0.95, 0.8, 0.3), 3.0)
	if not wreck.is_empty():
		_draw_weld()


## Over the body.
func draw_over() -> void:
	var r: float = e._radius
	for i: int in scrap_level:
		var angle: float = PI * 0.25 + TAU * float(i) / 4.0
		var out: Vector2 = Vector2.from_angle(angle)
		e.draw_line(out * r * 0.9, out * r * 1.55, Color(0.06, 0.06, 0.08), 9.0)
		e.draw_line(out * r * 0.9, out * r * 1.5, Color(0.5, 0.53, 0.57), 5.0)
		e.draw_line(out * r * 1.35, out * r * 1.55, e.accent_color, 5.0)
	if _alert_left > 0.0:
		var fill: float = 1.0 - _alert_left / ALERT_WINDUP
		e.draw_arc(Vector2.ZERO, r * (2.4 - fill), 0.0, TAU, 28, Color(1.0, 0.3, 0.2, 0.4 + 0.6 * fill), 3.0)


func _draw_spotlight() -> void:
	var data: EnemyData = e.data
	var seen: bool = _alarm_flash > 0.0
	var color: Color = Color(1.0, 0.25, 0.2) if seen else Color(1.0, 0.85, 0.65)
	var middle: float = search_angle() - e.rotation
	var half: float = deg_to_rad(data.search_half_degrees)
	var cone := PackedVector2Array([Vector2.ZERO])
	for i: int in 9:
		cone.append(Vector2.from_angle(middle - half + 2.0 * half * float(i) / 8.0) * data.search_range)
	e.draw_colored_polygon(cone, Color(color, 0.30 if seen else 0.14))
	e.draw_line(Vector2.ZERO, cone[1], Color(color, 0.45), 1.5)
	e.draw_line(Vector2.ZERO, cone[9], Color(color, 0.45), 1.5)


func _draw_weld() -> void:
	var data: EnemyData = wreck["data"]
	var place: Vector2 = e.to_local(wreck["position"])
	var fill: float = clampf(_weld_time / e.data.revive_seconds, 0.0, 1.0)
	for i: int in 5:  # Broken pieces, closer together as the weld advances.
		var out: Vector2 = Vector2.from_angle(TAU * float(i) / 5.0 - e.rotation)
		var piece: Vector2 = place + out * data.radius * (1.3 - 0.7 * fill)
		e.draw_rect(Rect2(piece - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.55, 0.57, 0.6, 0.5 + 0.5 * fill))
	if _weld_time <= 0.0:
		return
	e.draw_arc(place, data.radius * 1.8, 0.0, TAU * fill, 28, e.accent_color, 3.0)
	for i: int in 3:
		var jitter := Vector2(sin(e._age * 47.0 + float(i) * 9.0), cos(e._age * 39.0 + float(i) * 5.0)) * data.radius * 0.6
		e.draw_line(Vector2(e._radius, 0.0), place + jitter, Color(1.0, 0.85, 0.65, 0.9) if i > 0 else e.accent_color, 1.5)
