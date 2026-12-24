class_name EnemyTricks
extends RefCounted
## Mechanics of the factions of issue 242: Mining Consortium (rocks and charges), Carnival (juggling,
## surprise balloons, the stunt cannon), Clockmakers (needles that wait for the shared chime,
## pendulums, rewinding), Eclipse Court (the flash and its shadows, darkness) and The Signal
## (fallen ships that return, hops, mirrored flight).
## State lives here, one object per Enemy (`e`); each mechanic only runs if its data turns it on.

## Every waiting needle on the arena leaves at the same chime, this often (seconds).
const CHIME_PERIOD: float = 4.0
## A needle placed later than this before the chime would be unfair: none is placed.
const MIN_NEEDLE_WARNING: float = 1.0
## Meta of a ship that rocks blowing up cannot hurt (RockBreakerEffect sets it).
const ROCK_BLAST_PROOF: StringName = &"rock_blast_proof"
const REWIND_TIME: float = 0.9
const REWIND_STEP: float = 0.1
## The next hop is shown this long before it happens.
const HOP_WARNING: float = 0.45
## Rocks the herald raises so there is always somewhere to hide, and how far from the ship.
const PILLAR_COUNT: int = 3
const PILLAR_DISTANCE: float = 190.0
const PILLAR_RADIUS: float = 36.0
## Rocks closer than this to the ship already count as shelter.
const SHELTER_RANGE: float = 340.0
const FLASH_FADE: float = 0.5
## Never a full white screen.
const FLASH_ALPHA: float = 0.32
const SHADOW_LENGTH: float = 2400.0
const MIRROR_GAP: float = 190.0
## Health a fallen ship returns with.
const ECHO_HEALTH: float = 0.6

static var clock: float = 0.0
static var chimes: int = 0
static var _clock_users: Array[Enemy] = []
static var _clock_frame: int = -1
static var _relays: Array[Enemy] = []
## Ships that a relay will bring back: {data, affix, position, left, seconds}.
static var fallen: Array[Dictionary] = []
static var _fallen_frame: int = -1

## The enemy this belongs to.
var e: Enemy
## A balloon with a bomb inside instead of scrap.
var is_bomb: bool = false
## Brought back by a relay: destroying it again gives no reward.
var is_echo: bool = false
var balls_left: int = 0
var pivot: Vector2 = Vector2.ZERO
var has_rewound: bool = false
var rewind_left: float = 0.0
## Seconds to the flash while it is being announced (0 = not announced).
var flash_left: float = 0.0
var hop_to: Vector2 = Vector2.ZERO
var is_hop_marked: bool = false
## Charges on the arena: x, y and the seconds left.
var charges: PackedVector3Array = PackedVector3Array()

var _timer: float = 0.0
var _swing: float = 0.0
var _swing_side: float = 0.0
var _swing_axis: float = 0.0
var _path: PackedVector2Array = PackedVector2Array()
var _path_wait: float = 0.0
var _flash_glow: float = 0.0
var _seen_chimes: int = 0
var _mirror_center: Vector2 = Vector2.ZERO
var _mirror_wait: float = 0.0
var _shooter: Node2D


func _init(enemy: Enemy) -> void:
	e = enemy


## Called when the enemy enters play, after its data is set.
func reset() -> void:
	var data: EnemyData = e.data
	is_bomb = data.surprise_bomb_chance > 0.0 and randf() < data.surprise_bomb_chance
	is_echo = false
	balls_left = data.juggle_balls
	has_rewound = false
	rewind_left = 0.0
	flash_left = 0.0
	is_hop_marked = false
	charges.clear()
	_path.clear()
	_path_wait = 0.0
	_flash_glow = 0.0
	_mirror_wait = 0.0
	_timer = randf_range(0.5, 1.0) * maxf(maxf(data.rock_interval, data.charge_interval),
			maxf(maxf(data.needle_interval, data.flash_interval), data.hop_interval))
	if uses_clock():
		if _clock_users.is_empty():
			clock = 0.0
			chimes = 0
		_clock_users.append(e)
	_seen_chimes = chimes
	if data.is_relay:
		_relays.append(e)
	if data.swing_length > 0.0:
		_start_swing()
	if data.mirrors_target:
		_mirror_center = e.move_bounds.get_center() if e.move_bounds.has_area() else e.global_position * 0.5
		_listen_to(e._target)
	if data.dark_radius > 0.0:
		e.trick_requested.emit(e, &"veil", {})


## Called when the enemy leaves play (dead or removed).
func release() -> void:
	_clock_users.erase(e)
	if _relays.has(e):
		_relays.erase(e)
		if _relays.is_empty():
			fallen.clear()
	charges.clear()
	flash_left = 0.0
	_flash_glow = 0.0
	_listen_to(null)


func uses_clock() -> bool:
	return e.data.needle_interval > 0.0 or e.data.chime_volley > 0 or e.data.swing_length > 0.0


## A balloon with scrap does not blow up; everything else with a blast does.
func is_armed() -> bool:
	return e.data.blast_radius > 0.0 and (e.data.surprise_bomb_chance <= 0.0 or is_bomb)


static func time_to_chime() -> float:
	return CHIME_PERIOD - fmod(clock, CHIME_PERIOD)


# --- Movement -----------------------------------------------------------------

## True if a mechanic moved the enemy this frame, instead of its behavior.
func move(delta: float) -> bool:
	if rewind_left > 0.0:
		_play_rewind(delta)
		return true
	if e.data.swing_length > 0.0:
		_swing_on(delta)
		return true
	if e.data.hop_interval > 0.0:
		_hop(delta)
		e._weapons.update_fire(delta)
		return true
	if e.data.mirrors_target:
		_mirror(delta)
		return true
	return false


## The pivot stays on the far side of the weight, so the arc cuts the way to the ship.
func _start_swing() -> void:
	var away: Vector2 = Vector2.UP
	if is_instance_valid(e._target) and e.global_position != e._target.global_position:
		away = e._target.global_position.direction_to(e.global_position)
	pivot = e.global_position + away * e.data.swing_length
	_swing_axis = (-away).angle()
	_swing = 0.0
	_swing_side = 0.0


func _swing_on(delta: float) -> void:
	var data: EnemyData = e.data
	_swing += TAU / data.swing_seconds * e._speed_scale * delta
	# The pivot creeps after the ship; the axis follows it slowly.
	var to_target: Vector2 = e._target.global_position - pivot
	if to_target.length() > data.swing_length:
		pivot += to_target.normalized() * data.speed * e._speed_scale * delta
	_swing_axis = rotate_toward(_swing_axis, to_target.angle(), 0.35 * delta)
	var angle: float = _swing_axis + deg_to_rad(data.swing_degrees) * sin(_swing)
	e.global_position = pivot + Vector2.from_angle(angle) * data.swing_length
	e.rotation = angle + PI
	var side: float = signf(cos(_swing))
	if _swing_side != 0.0 and side != _swing_side:
		_place_needle()  # End of the arc.
	_swing_side = side
	e._weapons.hurt_if_near_segment(pivot, e.global_position, e._radius * 0.5, data.contact_damage)
	e.queue_redraw()


## Stands still and jumps; the outline shows where it will be.
func _hop(delta: float) -> void:
	_timer -= delta
	e.rotation = e.global_position.direction_to(e._target.global_position).angle()
	if not is_hop_marked and _timer <= HOP_WARNING:
		is_hop_marked = true
		var offset: Vector2 = e._target.global_position - e.global_position
		var ahead: Vector2 = offset.normalized() if offset.length() > e.data.preferred_distance else -offset.normalized()
		hop_to = e._movement.clamp_to_bounds(
				e.global_position + ahead.rotated(randf_range(-1.3, 1.3)) * e.data.hop_distance)
		e.queue_redraw()
	if is_hop_marked and _timer <= 0.0:
		NeonFx.ring(e.global_position, e.accent_color, e._radius * 1.4)
		e.global_position = hop_to
		is_hop_marked = false
		_timer = e.data.hop_interval
		Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
		e.queue_redraw()


## Always on the opposite side of the arena, never on top of the ship.
func _mirror(delta: float) -> void:
	var target: Vector2 = e._target.global_position
	var place: Vector2 = _mirror_center * 2.0 - target
	if place.distance_to(target) < MIRROR_GAP:
		var out: Vector2 = target.direction_to(e.global_position)
		place = target + (out if out != Vector2.ZERO else Vector2.RIGHT) * MIRROR_GAP
	e.global_position = e._movement.clamp_to_bounds(
			e.global_position.move_toward(place, e.data.speed * e._speed_scale * delta))
	e.rotation = e.global_position.direction_to(target).angle()


func _listen_to(target: Node2D) -> void:
	if is_instance_valid(_shooter) and _shooter.is_connected(&"shot_fired", _on_target_shot):
		_shooter.disconnect(&"shot_fired", _on_target_shot)
	_shooter = null
	if is_instance_valid(target) and target.has_signal(&"shot_fired"):
		_shooter = target
		_shooter.connect(&"shot_fired", _on_target_shot)


func _on_target_shot() -> void:
	if not e.is_active or _mirror_wait > 0.0 or e.is_ghost() or not is_instance_valid(e._target):
		return
	_mirror_wait = e.data.fire_interval
	e._weapons.fire()


# --- Every frame ----------------------------------------------------------------

func update(delta: float) -> void:
	var data: EnemyData = e.data
	if uses_clock():
		_tick_clock(delta)
	if data.is_relay:
		_tick_fallen(delta)
	if _mirror_wait > 0.0:
		_mirror_wait -= delta
	if data.rewind_seconds > 0.0 and not has_rewound:
		_remember(delta)
	if data.juggle_balls > 0 or data.surprise_bomb_chance > 0.0 or data.cloak_ring:
		e.queue_redraw()
	if data.rock_interval > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			_timer = data.rock_interval
			e.trick_requested.emit(e, &"rock", {"position": e.global_position, "radius": data.rock_radius})
	if data.charge_interval > 0.0:
		_update_charges(delta)
	if data.needle_interval > 0.0:
		_timer -= delta
		if _timer <= 0.0:
			_timer = data.needle_interval
			_place_needle()
	if data.flash_interval > 0.0:
		_update_flash(delta)


## Juggler: it throws its balls one by one and then waits for new ones.
func on_fired() -> void:
	if e.data.juggle_balls <= 0:
		return
	balls_left -= 1
	if balls_left <= 0:
		balls_left = e.data.juggle_balls
		e._fire_cooldown += e.data.juggle_reload


# --- Mining Consortium ------------------------------------------------------------

## A charge goes to the nearest rock around the ship, or to the floor next to it.
func _update_charges(delta: float) -> void:
	var data: EnemyData = e.data
	_timer -= delta
	if _timer <= 0.0 and e.global_position.distance_to(e._target.global_position) <= data.fire_range:
		_timer = data.charge_interval
		var place: Vector2 = e._target.global_position
		var rock: Vector3 = AsteroidField.nearest_rock(place, data.charge_reach)
		if rock.z > 0.0:
			place = Vector2(rock.x, rock.y)
		charges.append(Vector3(place.x, place.y, data.charge_fuse))
		Sfx.play_at(&"enemy_dash_windup", place)
	if charges.is_empty():
		return
	e.queue_redraw()
	for i: int in range(charges.size() - 1, -1, -1):
		var charge: Vector3 = charges[i]
		charge.z -= delta
		charges[i] = charge
		if charge.z <= 0.0:
			charges.remove_at(i)
			_detonate(Vector2(charge.x, charge.y))


func _detonate(center: Vector2) -> void:
	var data: EnemyData = e.data
	Sfx.play_variant_at(&"enemy_skill", data.id, center)
	NeonFx.ring(center, e.shot_color, data.charge_radius)
	# A ship with the Casco de obra takes nothing from rocks that blow up: they give no shards.
	var broke_rock: bool = AsteroidField.break_any(center, 4.0) > 0
	var is_safe: bool = broke_rock and is_instance_valid(e._target) and e._target.has_meta(ROCK_BLAST_PROOF)
	if e._projectiles != null and not is_safe:
		var start: float = randf() * TAU
		for i: int in data.charge_shards:
			var out: Vector2 = Vector2.from_angle(start + TAU * float(i) / float(data.charge_shards))
			e._projectiles.fire(center, out, data.projectile_speed * e._projectile_speed_scale,
					e.get_scaled_damage(data.projectile_damage), data.projectile_lifetime, e.shot_color, false, data.id)
	e.trick_requested.emit(e, &"charge", {"position": center})


# --- Clockmakers --------------------------------------------------------------------

## One clock for the whole arena: the first clockmaker to run each frame moves it.
func _tick_clock(delta: float) -> void:
	var frame: int = Engine.get_physics_frames()
	if frame != _clock_frame:
		_clock_frame = frame
		var before: float = clock
		clock += delta
		if floori(clock / CHIME_PERIOD) != floori(before / CHIME_PERIOD):
			chimes += 1
			Sfx.play_variant_at(&"enemy_skill", &"great_dial", e.global_position)
		elif floori(clock) != floori(before):
			Sfx.play_variant_at(&"enemy_skill", &"second_hand", e.global_position)
	e.queue_redraw()
	if _seen_chimes != chimes:
		_seen_chimes = chimes
		if e.data.chime_volley > 0 and chimes % e.data.chime_volley == 0:
			e._weapons.release_ring(e.data.burst_count, e.data.projectile_speed)
			NeonFx.ring(e.global_position, e.accent_color, e._radius * 5.0)
			e.alarm_raised.emit(e)


## A needle that stays in the air, pointing where it will go, until the chime.
func _place_needle() -> void:
	var wait: float = time_to_chime()
	if e._projectiles == null or wait < MIN_NEEDLE_WARNING:
		return
	var needle: EnemyProjectile = e._weapons.shoot(
			e.global_position.direction_to(e._target.global_position), e.data.projectile_speed)
	if needle != null:
		needle.hold(wait)


## Its last seconds, so it can go back to them.
func _remember(delta: float) -> void:
	_path_wait -= delta
	if _path_wait > 0.0:
		return
	_path_wait = REWIND_STEP
	_path.append(e.global_position)
	if _path.size() > ceili(e.data.rewind_seconds / REWIND_STEP):
		_path.remove_at(0)
	e.queue_redraw()


## The hit that would destroy it sends it back in time, once. False = it dies.
func try_rewind() -> bool:
	if e.data.rewind_seconds <= 0.0 or has_rewound or _path.is_empty():
		return false
	has_rewound = true
	rewind_left = REWIND_TIME
	e.health = maxi(1, ceili(float(e.max_health) * e.data.rewind_health))
	e.grant_ghost(REWIND_TIME)
	e._weapons.set_charging(false)
	Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
	NeonFx.ring(e.global_position, e.accent_color, e._radius * 2.5)
	return true


func _play_rewind(delta: float) -> void:
	rewind_left -= delta
	var share: float = clampf(rewind_left / REWIND_TIME, 0.0, 1.0)
	e.global_position = _path[mini(int(share * float(_path.size())), _path.size() - 1)]
	e.rotation -= TAU * delta
	e.queue_redraw()
	if rewind_left <= 0.0:
		e.global_position = _path[0]
		_path.clear()
		NeonFx.ring(e.global_position, e.accent_color, e._radius * 2.5)


# --- Eclipse Court --------------------------------------------------------------------

## Announces the flash, makes sure there are rocks to hide behind, and burns what they do not cover.
func _update_flash(delta: float) -> void:
	if _flash_glow > 0.0:
		_flash_glow -= delta
		e.queue_redraw()
	if flash_left <= 0.0:
		_timer -= delta
		if _timer <= 0.0 and e.global_position.distance_to(e._target.global_position) <= e.data.flash_range:
			_timer = e.data.flash_interval
			flash_left = e.data.flash_windup
			Sfx.play_variant_at(&"enemy_warn", e.data.id, e.global_position)
			_raise_pillars()
		return
	flash_left -= delta
	e.queue_redraw()
	if flash_left > 0.0:
		return
	flash_left = 0.0
	_flash_glow = FLASH_FADE
	Sfx.play_variant_at(&"enemy_skill", e.data.id, e.global_position)
	if not is_shaded(e._target.global_position) and e._target.has_method(&"take_damage"):
		HitSource.mark(e.data.id)
		e._target.call(&"take_damage", e.get_scaled_damage(e.data.projectile_damage))


func _raise_pillars() -> void:
	var center: Vector2 = e._target.global_position
	if AsteroidField.nearest_rock(center, SHELTER_RANGE).z > 0.0:
		return
	var start: float = randf() * TAU
	for i: int in PILLAR_COUNT:
		var place: Vector2 = center + Vector2.from_angle(start + TAU * float(i) / float(PILLAR_COUNT)) * PILLAR_DISTANCE
		e.trick_requested.emit(e, &"rock", {"position": e._movement.clamp_to_bounds(place), "radius": PILLAR_RADIUS})


## True if a rock stands between the flash and `point`.
func is_shaded(point: Vector2) -> bool:
	for rock: Vector3 in AsteroidField.rocks_near(e.global_position, e.data.flash_range):
		var center := Vector2(rock.x, rock.y)
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(center, e.global_position, point)
		if closest.distance_to(center) <= rock.z:
			return true
	return false


# --- The Signal -------------------------------------------------------------------------

## A ship of The Signal fell: while a relay lives, it comes back where it died.
static func on_enemy_down(enemy: Enemy) -> void:
	if enemy.data.echo_seconds > 0.0 and not _relays.is_empty() and enemy.health <= 0:
		fallen.append({"data": enemy.data, "affix": enemy.affix, "position": enemy.global_position,
				"left": enemy.data.echo_seconds})


func _tick_fallen(delta: float) -> void:
	if not fallen.is_empty():
		e.queue_redraw()
	var frame: int = Engine.get_physics_frames()
	if frame == _fallen_frame:
		return
	_fallen_frame = frame
	for i: int in range(fallen.size() - 1, -1, -1):
		fallen[i]["left"] = float(fallen[i]["left"]) - delta
		if float(fallen[i]["left"]) <= 0.0:
			e.trick_requested.emit(e, &"echo", fallen[i])
			fallen.remove_at(i)
	if fallen.is_empty():
		e.queue_redraw()


# --- Drawing ------------------------------------------------------------------------------

## Under the body, in the enemy's local space.
func draw_under() -> void:
	var data: EnemyData = e.data
	var r: float = e._radius
	if data.surprise_bomb_chance > 0.0:
		var blink: bool = is_bomb and fmod(e._age * 3.0, 1.0) < 0.5
		var glow: Color = Color(1.0, 0.2, 0.15) if is_bomb else Color(1.0, 0.85, 0.3)
		e.draw_circle(Vector2.ZERO, r * 1.8, Color(glow, 0.34 if blink else 0.16))
		e.draw_arc(Vector2.ZERO, r * 1.8, 0.0, TAU, 28, Color(glow, 0.95 if blink else 0.6), 2.0)
	if uses_clock():
		_draw_clock(r)
	if data.is_relay or is_hop_marked or not charges.is_empty() or data.swing_length > 0.0 \
			or flash_left > 0.0 or _flash_glow > 0.0 or (_path.size() > 1 and data.rewind_seconds > 0.0):
		e.draw_set_transform_matrix(e.global_transform.affine_inverse())
		_draw_on_arena(r)
		e.draw_set_transform_matrix(Transform2D.IDENTITY)


## Over the body.
func draw_over() -> void:
	var data: EnemyData = e.data
	var r: float = e._radius
	for i: int in balls_left:
		var ball: Vector2 = Vector2.from_angle(e._age * 3.0 + TAU * float(i) / float(data.juggle_balls)) * r * 1.8
		e.draw_circle(ball, 7.0, Color(0.1, 0.02, 0.05))
		e.draw_circle(ball, 5.5, e.shot_color)
		e.draw_circle(ball + Vector2(-1.5, -1.5), 1.8, Color.WHITE)
	if data.cloak_ring:
		e.draw_arc(Vector2.ZERO, r * 1.15, 0.0, TAU, 28, Color(e.accent_color, 0.55), 2.0)
	if data.rock_guard and not e._is_guard_broken:
		_draw_rock_guard(r)


## Same countdown on every clockmaker: the ring empties and turns white in the last second.
func _draw_clock(r: float) -> void:
	var left: float = time_to_chime()
	var color: Color = Color.WHITE if left < 1.0 else e.accent_color
	var reach: float = r * 1.9
	e.draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, Color(color, 0.2), 2.0)
	var top: float = -PI * 0.5 - e.rotation
	e.draw_arc(Vector2.ZERO, reach, top, top + TAU * left / CHIME_PERIOD, 40, Color(color, 0.9), 3.0 if left >= 1.0 else 5.0)
	if e.data.chime_volley <= 0:
		return
	# The great dial: its hand reaches twelve when every enemy shoots.
	var turns: float = (float(chimes % e.data.chime_volley) + fmod(clock, CHIME_PERIOD) / CHIME_PERIOD) / float(e.data.chime_volley)
	for i: int in 12:
		var mark: Vector2 = Vector2.from_angle(top + TAU * float(i) / 12.0)
		e.draw_line(mark * r * 2.2, mark * r * (2.6 if i == 0 else 2.4), Color(color, 0.8), 4.0 if i == 0 else 2.0)
	e.draw_line(Vector2.ZERO, Vector2.from_angle(top + TAU * turns) * r * 2.3, Color(1.0, 0.35, 0.25), 3.0)


## Global coordinates.
func _draw_on_arena(r: float) -> void:
	var data: EnemyData = e.data
	var at: Vector2 = e.global_position
	if data.swing_length > 0.0:
		var half: float = deg_to_rad(data.swing_degrees)
		e.draw_arc(pivot, data.swing_length, _swing_axis - half, _swing_axis + half, 32, Color(e.accent_color, 0.3), 2.0)
		e.draw_line(pivot, at, Color(0.18, 0.1, 0.03), 7.0)
		e.draw_line(pivot, at, Color(0.73, 0.52, 0.16), 4.0)
		e.draw_circle(pivot, 8.0, Color(0.88, 0.69, 0.29))
	if data.rewind_seconds > 0.0:
		for i: int in range(0, _path.size(), 3):
			e.draw_circle(_path[i], 3.0, Color(e.accent_color, 0.25 + 0.3 * float(i) / float(_path.size())))
		if not has_rewound and not _path.is_empty():
			e.draw_arc(_path[0], r, 0.0, TAU, 24, Color(e.accent_color, 0.3), 1.5)
	if is_hop_marked:
		e.draw_arc(hop_to, r * 1.2, 0.0, TAU, 24, Color(e.accent_color, 0.9), 2.0)
		e.draw_dashed_line(at, hop_to, Color(e.accent_color, 0.4), 1.5, 8.0)
	for charge: Vector3 in charges:
		var spot := Vector2(charge.x, charge.y)
		var fill: float = 1.0 - clampf(charge.z / data.charge_fuse, 0.0, 1.0)
		e.draw_circle(spot, data.charge_radius, Color(1.0, 0.25, 0.15, 0.05 + 0.12 * fill))
		e.draw_arc(spot, data.charge_radius, 0.0, TAU, 40, Color(1.0, 0.25, 0.15, 0.5), 2.0)
		e.draw_arc(spot, data.charge_radius * fill, 0.0, TAU, 32, Color(1.0, 0.8, 0.3, 0.8), 2.0)
		for k: int in 3:
			e.draw_rect(Rect2(spot + Vector2(-10.0 + 7.0 * float(k), -9.0), Vector2(6.0, 18.0)), Color(0.8, 0.2, 0.12))
		e.draw_rect(Rect2(spot + Vector2(-11.0, -2.0), Vector2(22.0, 4.0)), Color(0.1, 0.08, 0.06))
	if data.is_relay:
		for lost: Dictionary in fallen:
			var place: Vector2 = lost["position"]
			var share: float = 1.0 - clampf(float(lost["left"]) / (lost["data"] as EnemyData).echo_seconds, 0.0, 1.0)
			e.draw_dashed_line(at, place, Color(e.accent_color, 0.55), 2.0, 9.0)
			e.draw_arc(place, 20.0, -PI * 0.5, -PI * 0.5 + TAU * share, 28, Color(e.accent_color, 0.95), 3.0)
			for k: int in 4:
				var slip: float = sin(e._age * 23.0 + float(k) * 2.1) * 7.0
				e.draw_rect(Rect2(place + Vector2(-12.0 + slip, -10.0 + 6.0 * float(k)), Vector2(24.0, 3.0)), Color(e.accent_color, 0.25 + 0.6 * share))
	if flash_left > 0.0 or _flash_glow > 0.0:
		_draw_flash(at, r)


## The shadows show from the start of the countdown: that is where the ship is safe.
func _draw_flash(at: Vector2, r: float) -> void:
	var data: EnemyData = e.data
	var glow: float = clampf(_flash_glow / FLASH_FADE, 0.0, 1.0)
	if glow > 0.0:
		e.draw_circle(at, data.flash_range, Color(1.0, 0.98, 0.9, FLASH_ALPHA * glow))
	var share: float = 1.0 - clampf(flash_left / data.flash_windup, 0.0, 1.0)
	for rock: Vector3 in AsteroidField.rocks_near(at, data.flash_range):
		var center := Vector2(rock.x, rock.y)
		var out: Vector2 = at.direction_to(center)
		var spread: float = asin(clampf(rock.z / maxf(at.distance_to(center), rock.z), 0.0, 0.95))
		var side: Vector2 = out.orthogonal() * rock.z
		var shadow := PackedVector2Array([center - side, center + side,
				center + side + out.rotated(-spread) * SHADOW_LENGTH, center - side + out.rotated(spread) * SHADOW_LENGTH])
		e.draw_colored_polygon(shadow, Color(0.02, 0.02, 0.06, 0.55))
		e.draw_line(shadow[0], shadow[3], Color(e.accent_color, 0.35), 1.5)
		e.draw_line(shadow[1], shadow[2], Color(e.accent_color, 0.35), 1.5)
	if flash_left <= 0.0:
		return
	e.draw_arc(at, r * 2.4, -PI * 0.5, -PI * 0.5 + TAU * share, 40, Color.WHITE, 5.0)
	e.draw_arc(at, r * (2.4 + 2.0 * fmod(flash_left, 1.0)), 0.0, TAU, 40, Color(e.accent_color, 0.5), 2.0)


func _draw_rock_guard(r: float) -> void:
	var half: float = deg_to_rad(e.data.guard_degrees) * 0.8
	var left: int = maxi(1, ceili(5.0 * e._abilities.guard_fraction()))
	for i: int in left:
		var angle: float = 0.0 if left == 1 else lerpf(-half, half, float(i) / float(left - 1))
		var center: Vector2 = Vector2.from_angle(angle) * r * 1.55
		var rock := PackedVector2Array()
		var core := PackedVector2Array()
		for k: int in 7:
			var corner: Vector2 = Vector2.from_angle(TAU * float(k) / 7.0 + float(i)) * r * (0.4 if k % 2 == 0 else 0.34)
			rock.append(center + corner * 1.2)
			core.append(center + corner)
		e.draw_colored_polygon(rock, Color(0.09, 0.08, 0.1))
		e.draw_colored_polygon(core, Color.WHITE if e._guard_flash > 0.0 else Color(0.45, 0.42, 0.44))
