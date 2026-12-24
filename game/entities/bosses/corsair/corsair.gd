class_name Corsair
extends Boss
## Corsario Ancla. The hull is three parts along the keel and each gun is a part
## with its own health: broken guns stop firing until the next phase, when the
## crew mounts them again. See CorsairData for the attacks.

enum Attack { SAIL, BROADSIDE_WINDUP, BROADSIDE, ANCHOR_AIM, ANCHOR_LOCK, ANCHOR_FLY, ANCHOR_DRAG, ANCHOR_RETURN }

## Distance along the keel and radius of each hull part.
const HULL: Array[Vector2] = [Vector2(-46.0, 28.0), Vector2(-4.0, 36.0), Vector2(38.0, 27.0)]
## Guns of one side: distance along the keel (they match the sprite).
const GUN_KEEL: Array[float] = [-32.0, -14.4, 3.2, 20.8]
const GUN_BEAM: float = 58.0
const GUN_RADIUS: float = 9.0
const BOW: float = 62.0
const CHAIN_LINK: float = 13.0
## Threat 5: mines in the wall, the gap included.
const WALL_MINES: int = 9

var attack: Attack = Attack.SAIL
## Direction of the bow (global angle).
var heading: float = 0.0
var anchor_position: Vector2 = Vector2.ZERO

var _hull: Array[BossPart] = []
## Port guns (side -1) first, then starboard (+1).
var _guns: Array[BossPart] = []
var _left: float = 0.0
var _shots_left: int = 0
var _anchor_direction: Vector2 = Vector2.RIGHT
var _anchor_travel: float = 0.0
var _next: int = 0
var _crew_left: float = 0.0
var _art: PixelShipArt
var _anchor_art: PixelShipArt


func corsair_data() -> CorsairData:
	return data as CorsairData


func get_guns() -> Array[BossPart]:
	return _guns


func get_hull() -> Array[BossPart]:
	return _hull


func _get_intro_radius() -> float:
	return 95.0


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = BossSprites.get_art(&"corsair", data.edge_color)
	_anchor_art = BossSprites.get_art(&"corsair_anchor", data.edge_color)
	for section: Vector2 in HULL:
		_hull.append(_new_part(section.y, data.contact_damage))
	for i: int in GUN_KEEL.size() * 2:
		_guns.append(_new_part(GUN_RADIUS, 0))
	if get_target() != null:
		heading = (get_target().global_position - global_position).angle() + PI * 0.5
	_place_parts()


func _new_part(part_radius: float, contact: int) -> BossPart:
	var part := BossPart.new()
	part.radius = part_radius
	part.contact_damage = contact
	part.color = data.color
	part.hit.connect(_on_part_hit)
	add_child(part)
	return part


func _on_fight_started() -> void:
	for part: BossPart in _hull:
		part.set_active(true)
	_mount_guns()
	_crew_left = corsair_data().crew_interval * 0.3
	_sail()


func _mount_guns() -> void:
	for gun: BossPart in _guns:
		gun.health = corsair_data().cannon_health
		gun.set_active(true)


func _fight(delta: float) -> void:
	var stats: CorsairData = corsair_data()
	_left -= delta
	match attack:
		Attack.SAIL:
			_steer(delta)
			if _left <= 0.0:
				_start_next_attack()
		Attack.BROADSIDE_WINDUP:
			if _left <= 0.0:
				attack = Attack.BROADSIDE
				_shots_left = stats.broadside_shots
				_left = 0.0
		Attack.BROADSIDE:
			if _left <= 0.0:
				_fire_guns()
				_shots_left -= 1
				_left = stats.broadside_interval
				if _shots_left <= 0:
					_sail()
		Attack.ANCHOR_AIM:
			_anchor_direction = _get_bow().direction_to(get_target().global_position)
			_turn_to(_anchor_direction.angle(), delta * 2.0)
			if _left <= 0.0:
				attack = Attack.ANCHOR_LOCK
				_left = stats.anchor_lock_time
				get_telegraph().warn_line(_get_bow(), _get_bow() + _anchor_direction * stats.anchor_range,
						stats.anchor_radius * 2.0, _left, Color(1.0, 0.25, 0.2))
		Attack.ANCHOR_LOCK:
			if _left <= 0.0:
				attack = Attack.ANCHOR_FLY
				anchor_position = _get_bow()
				_anchor_travel = 0.0
				Sfx.play_at(&"corsair_anchor", anchor_position)
		Attack.ANCHOR_FLY:
			_fly_anchor(delta)
		Attack.ANCHOR_DRAG:
			_drag_target(delta)
		Attack.ANCHOR_RETURN:
			anchor_position = anchor_position.move_toward(_get_bow(), stats.anchor_speed * delta)
			if anchor_position.distance_squared_to(_get_bow()) < 16.0:
				_sail()
	_update_crew(delta)
	_place_parts()
	queue_redraw()


func _sail() -> void:
	attack = Attack.SAIL
	_left = corsair_data().attack_pause / get_tempo()


## Broadsides every other time; in between, mines and (from phase 2) the anchor.
func _start_next_attack() -> void:
	_next += 1
	if _next % 2 == 1 and _has_guns():
		_start_broadside()
	elif phase >= 1 and _next % 4 == 2:
		attack = Attack.ANCHOR_AIM
		_left = corsair_data().anchor_aim_time
	else:
		_drop_mines()
		_sail()


func _has_guns() -> bool:
	for gun: BossPart in _guns:
		if gun.is_active:
			return true
	return false


func _start_broadside() -> void:
	var stats: CorsairData = corsair_data()
	attack = Attack.BROADSIDE_WINDUP
	_left = stats.broadside_windup / sqrt(get_tempo())
	for i: int in _guns.size():
		if _fires(i):
			var from: Vector2 = _guns[i].global_position
			get_telegraph().warn_line(from, from + _get_beam(i) * stats.warning_length, GUN_RADIUS * 1.6, _left, data.projectile_color)


## Phase 1: only the side that faces the ship. Later, both.
func _fires(gun: int) -> bool:
	if not _guns[gun].is_active:
		return false
	return phase >= 1 or _get_beam(gun).dot(get_target().global_position - global_position) >= 0.0


func _fire_guns() -> void:
	for i: int in _guns.size():
		if _fires(i):
			fire_bullet(_guns[i].global_position + _get_beam(i) * GUN_RADIUS, _get_beam(i))


func _drop_mines() -> void:
	var stats: CorsairData = corsair_data()
	var around: float = randf() * TAU
	for i: int in stats.mine_count:
		var offset: Vector2 = Vector2.from_angle(around + TAU * float(i) / float(stats.mine_count)) * stats.mine_radius * 1.35
		var center: Vector2 = clamp_to_arena(get_target().global_position + offset, 20.0)
		get_hazards().add_blast(center, stats.mine_radius, stats.mine_fuse / sqrt(get_tempo()) + 0.12 * i,
				stats.mine_damage, Color(1.0, 0.78, 0.25), _on_mine_blown)


func _on_mine_blown(center: Vector2) -> void:
	fire_ring(center, corsair_data().mine_bullets, randf() * TAU, 0.7)


func _fly_anchor(delta: float) -> void:
	var stats: CorsairData = corsair_data()
	var step: float = stats.anchor_speed * delta
	var from: Vector2 = anchor_position
	anchor_position += _anchor_direction * step
	_anchor_travel += step
	var target: Node2D = get_target()
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(target.global_position, from, anchor_position)
	if closest.distance_to(target.global_position) <= stats.anchor_radius and not _is_untouchable(target):
		anchor_position = target.global_position
		hurt_target(stats.anchor_damage)
		attack = Attack.ANCHOR_DRAG
		_left = stats.drag_time
		NeonFx.shake(0.3)
	elif _anchor_travel >= stats.anchor_range:
		attack = Attack.ANCHOR_RETURN


## Reels the ship in. Walls still stop it, and an intangible ship slips off.
func _drag_target(delta: float) -> void:
	var target: Node2D = get_target()
	var bow: Vector2 = _get_bow()
	if _left <= 0.0 or _is_untouchable(target) or target.global_position.distance_to(bow) < 70.0:
		attack = Attack.ANCHOR_RETURN
		return
	var motion: Vector2 = target.global_position.direction_to(bow) * corsair_data().drag_speed * delta
	var body: PhysicsBody2D = target as PhysicsBody2D
	if body != null:
		body.move_and_collide(motion)
	else:
		target.global_position += motion
	anchor_position = target.global_position


func _is_untouchable(target: Node2D) -> bool:
	return target.has_method(&"is_intangible") and target.call(&"is_intangible")


func _update_crew(delta: float) -> void:
	var stats: CorsairData = corsair_data()
	if phase < 2 or stats.crew_enemy == null:
		return
	_crew_left -= delta
	if _crew_left > 0.0:
		return
	_crew_left = stats.crew_interval
	if count_minions() < stats.crew_limit:
		get_telegraph().warn_circle(global_position, 110.0, 0.5, data.color)
		minions_requested.emit(stats.crew_enemy, stats.crew_count, global_position)


## Sails across the ship's line of sight: the bow aims to the side and leans in
## or out to keep the distance. Near the border it heads back to the center.
func _steer(delta: float) -> void:
	var stats: CorsairData = corsair_data()
	var to_target: Vector2 = get_target().global_position - global_position
	var side: float = 1.0 if Vector2.from_angle(heading).cross(to_target) >= 0.0 else -1.0
	var lean: float = clampf((to_target.length() - stats.preferred_distance) / 250.0, -0.6, 1.0)
	var wanted: float = to_target.angle() - side * PI * 0.5 * (1.0 - lean * 0.7)
	var ahead: Vector2 = global_position + Vector2.from_angle(heading) * 90.0
	if ahead != clamp_to_arena(ahead, data.arena_margin):
		wanted = (move_bounds.get_center() - global_position).angle()
	_turn_to(wanted, delta)
	global_position = clamp_to_arena(global_position + Vector2.from_angle(heading) * stats.speed * get_tempo() * delta, data.arena_margin)


func _turn_to(angle: float, delta: float) -> void:
	heading = rotate_toward(heading, angle, corsair_data().turn_speed * get_tempo() * delta)


func _get_bow() -> Vector2:
	return global_position + Vector2.from_angle(heading) * BOW


func _get_beam(gun: int) -> Vector2:
	return Vector2.from_angle(heading + PI * 0.5 * (-1.0 if gun < GUN_KEEL.size() else 1.0))


func _place_parts() -> void:
	var keel: Vector2 = Vector2.from_angle(heading)
	for i: int in _hull.size():
		_hull[i].position = keel * HULL[i].x
	for i: int in _guns.size():
		_guns[i].position = keel * GUN_KEEL[i % GUN_KEEL.size()] + _get_beam(i) * GUN_BEAM


func _on_part_hit(part: BossPart, amount: int) -> void:
	if not is_fighting or not part.is_active:
		return
	if _guns.has(part):
		part.health -= amount
		if part.health <= 0:
			part.set_active(false)
			NeonFx.explosion(part.global_position, data.color, 16.0)
	apply_damage(amount)


func _on_phase_started(_new_phase: int) -> void:
	if is_fighting:
		_mount_guns()


## Threat 5, "Campo minado": a wall of mines falls across the ship's way, one
## after another, with a gap to slip through.
func _threat_attack() -> void:
	var ship: Vector2 = get_target().global_position
	var wall: Vector2 = global_position.direction_to(ship).orthogonal() * (1.0 if randf() < 0.5 else -1.0)
	var spacing: float = corsair_data().mine_radius * 1.7
	var gap: int = randi_range(1, WALL_MINES - 2)
	for i: int in WALL_MINES:
		if i == gap:
			continue
		var center: Vector2 = ship + wall * spacing * (float(i) - float(WALL_MINES - 1) * 0.5)
		if center != clamp_to_arena(center, 20.0):
			continue
		get_hazards().add_blast(center, corsair_data().mine_radius, 1.1 + 0.1 * i, corsair_data().mine_damage,
				Color(1.0, 0.5, 0.2), _on_mine_blown)


func _on_defeated() -> void:
	for part: BossPart in _hull + _guns:
		part.set_active(false)


func _draw() -> void:
	if is_fighting and _art != null:
		var charging: bool = attack == Attack.BROADSIDE_WINDUP
		var flashing: bool = _hull.any(func(part: BossPart) -> bool: return part.is_flashing())
		_art.draw_at(self, Vector2.ZERO, heading, BossSprites.tint(flashing))
		for i: int in _guns.size():
			var muzzle: Vector2 = _guns[i].position + _get_beam(i) * 6.0
			if not _guns[i].is_active:
				# Broken gun: soot and an ember.
				draw_circle(_guns[i].position, GUN_RADIUS, Color(0.06, 0.03, 0.03, 0.9))
				draw_circle(_guns[i].position, 2.5, Color(1.0, 0.35, 0.1))
			elif charging and _fires(i):
				draw_circle(muzzle, 9.0, Color(data.projectile_color, 0.35))
				draw_circle(muzzle, 4.5, Color(2.2, 1.7, 1.0))
		_draw_anchor()
	super()


func _draw_anchor() -> void:
	if attack == Attack.ANCHOR_AIM:
		var from: Vector2 = _get_bow() - global_position
		draw_line(from, from + _anchor_direction * corsair_data().anchor_range, Color(1.0, 0.25, 0.2, 0.7), 2.0)
	if attack != Attack.ANCHOR_FLY and attack != Attack.ANCHOR_DRAG and attack != Attack.ANCHOR_RETURN:
		return
	var bow: Vector2 = _get_bow() - global_position
	var tip: Vector2 = anchor_position - global_position
	var links: int = int(bow.distance_to(tip) / CHAIN_LINK)
	for i: int in links:
		var at: Vector2 = bow.lerp(tip, (float(i) + 0.5) / float(links))
		draw_circle(at, 4.5, Color(0.08, 0.06, 0.08))
		draw_circle(at, 3.0, Color(0.55, 0.5, 0.48) if i % 2 == 0 else Color(0.36, 0.32, 0.32))
	if _anchor_art != null:
		_anchor_art.draw_at(self, tip, _anchor_direction.angle())
