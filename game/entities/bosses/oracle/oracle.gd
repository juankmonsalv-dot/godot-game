class_name Oracle
extends Boss
## Oráculo del Vacío. The mirrors are parts with their own health (it is not the
## boss's): hitting one sends the shot back. Broken mirrors return with the next
## phase. Clones vanish when hit enough or at the next jump.

const RITUAL_POINTS: int = 3
const MAX_MIRRORS: int = 4
const CLONES: int = RITUAL_POINTS - 1
const REFLECT_COLOR := Color(1.0, 0.31, 0.78)
## Never lands closer than this to the ship.
const SAFE_LANDING: float = 210.0
const ECLIPSE_ORBS: int = 20
const ECLIPSE_RADIUS: float = 300.0
const ECLIPSE_GAP_DEGREES: float = 70.0

enum Attack { PAUSE, LITANY_WINDUP, LITANY, JUMP_WINDUP }

var attack: Attack = Attack.PAUSE

var _body: BossPart
var _mirrors: Array[BossPart] = []
var _mirror_wait: PackedFloat32Array = PackedFloat32Array()
var _clones: Array[BossPart] = []
var _mirror_angle: float = 0.0
var _left: float = 0.0
var _jump_left: float = 0.0
var _litany_shot: int = 0
var _litany_angle: float = 0.0
var _litany_turn: float = 1.0
var _destination: Vector2 = Vector2.ZERO
var _ritual_center: Vector2 = Vector2.ZERO
var _age: float = 0.0
var _art: PixelShipArt
var _mirror_art: PixelShipArt


func oracle_data() -> OracleData:
	return data as OracleData


func get_body() -> BossPart:
	return _body


func get_active_mirrors() -> Array[BossPart]:
	return _mirrors.filter(func(part: BossPart) -> bool: return part.is_active)


func get_active_clones() -> Array[BossPart]:
	return _clones.filter(func(part: BossPart) -> bool: return part.is_active)


func _get_intro_radius() -> float:
	return 85.0


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var stats: OracleData = oracle_data()
	_art = BossSprites.get_art(&"oracle", data.edge_color)
	_mirror_art = BossSprites.get_art(&"oracle_mirror", data.edge_color)
	_body = _new_part(stats.body_radius, data.contact_damage, _on_body_hit)
	for i: int in CLONES:
		_clones.append(_new_part(stats.body_radius, 0, _on_clone_hit))
	for i: int in MAX_MIRRORS:
		_mirrors.append(_new_part(stats.mirror_radius, 0, _on_mirror_hit))
	_mirror_wait.resize(MAX_MIRRORS)
	_ritual_center = clamp_to_arena(global_position, stats.ritual_radius + data.arena_margin)


func _new_part(part_radius: float, contact: int, on_hit: Callable) -> BossPart:
	var part := BossPart.new()
	part.radius = part_radius
	part.contact_damage = contact
	part.color = data.color
	part.hit.connect(on_hit)
	add_child(part)
	return part


func _on_fight_started() -> void:
	_body.set_active(true)
	_mirror_angle = (get_target().global_position - global_position).angle() if get_target() != null else 0.0
	_raise_mirrors()
	_jump_left = oracle_data().jump_interval
	_pause()


## Phases 1 and 2: two guards. Phase 3: four in orbit.
func _raise_mirrors() -> void:
	var count: int = MAX_MIRRORS if phase >= 2 else 2
	for i: int in MAX_MIRRORS:
		_mirrors[i].health = oracle_data().mirror_health
		_mirrors[i].set_active(i < count)
	_place_mirrors()


func _fight(delta: float) -> void:
	var stats: OracleData = oracle_data()
	_age += delta
	_left -= delta
	_jump_left -= delta
	match attack:
		Attack.PAUSE:
			if _jump_left <= 0.0:
				_start_jump()
			elif _left <= 0.0:
				attack = Attack.LITANY_WINDUP
				_left = stats.litany_windup / sqrt(get_tempo())
				for caster: Vector2 in _get_casters():
					get_telegraph().warn_cone(caster, caster.direction_to(get_target().global_position),
							stats.litany_spread_degrees, 250.0, _left, data.projectile_color)
		Attack.LITANY_WINDUP:
			if _left <= 0.0:
				attack = Attack.LITANY
				_left = 0.0
				_litany_shot = 0
				_litany_turn = -_litany_turn
				_litany_angle = (get_target().global_position - global_position).angle()
		Attack.LITANY:
			while _left <= 0.0 and attack == Attack.LITANY:
				_sing()
				_left += stats.litany_interval / get_tempo()
		Attack.JUMP_WINDUP:
			if _left <= 0.0:
				_jump()
	for i: int in MAX_MIRRORS:
		_mirror_wait[i] -= delta
	if phase >= 2:
		_mirror_angle += stats.orbit_speed * delta
	else:
		_mirror_angle = rotate_toward(_mirror_angle, (get_target().global_position - global_position).angle(),
				stats.mirror_turn_speed * get_tempo() * delta)
	_place_mirrors()
	queue_redraw()


func _pause() -> void:
	attack = Attack.PAUSE
	_left = oracle_data().attack_pause / get_tempo()


func _get_casters() -> Array[Vector2]:
	var casters: Array[Vector2] = [global_position]
	for clone: BossPart in get_active_clones():
		casters.append(clone.global_position)
	return casters


## One note: the sweep turns while the orbs fly, so together they draw a curve.
## Clones sing fewer notes.
func _sing() -> void:
	var stats: OracleData = oracle_data()
	var t: float = float(_litany_shot) / float(maxi(1, stats.litany_count - 1)) - 0.5
	var turn: float = t * deg_to_rad(stats.litany_spread_degrees) * _litany_turn
	fire_bullet(global_position, Vector2.from_angle(_litany_angle + turn))
	if phase >= 1:
		fire_bullet(global_position, Vector2.from_angle(_litany_angle - turn), 0.8)
	var every: int = maxi(1, stats.litany_count / stats.clone_litany_count)
	if _litany_shot % every == 0:
		for clone: BossPart in get_active_clones():
			var aim: float = (get_target().global_position - clone.global_position).angle()
			fire_bullet(clone.global_position, Vector2.from_angle(aim + turn), 0.8)
	_litany_shot += 1
	if _litany_shot >= stats.litany_count:
		_pause()


func _get_ritual_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i: int in RITUAL_POINTS:
		var angle: float = -PI * 0.5 + TAU * float(i) / float(RITUAL_POINTS)
		points.append(clamp_to_arena(_ritual_center + Vector2.from_angle(angle) * oracle_data().ritual_radius, data.arena_margin))
	return points


## Marks where it lands: from phase 2 all three points, without saying which is real.
func _start_jump() -> void:
	var stats: OracleData = oracle_data()
	attack = Attack.JUMP_WINDUP
	_left = stats.jump_windup / sqrt(get_tempo())
	# The circle follows the ship, so the fight never drifts away from it.
	_ritual_center = clamp_to_arena(get_target().global_position, stats.ritual_radius + data.arena_margin)
	var points: Array[Vector2] = _get_ritual_points()
	points.shuffle()
	points.sort_custom(func(a: Vector2, _b: Vector2) -> bool: return a.distance_to(global_position) > 60.0 \
			and _b.distance_to(global_position) <= 60.0)
	_destination = points[0]
	for i: int in points.size():
		if i == 0 or phase >= 1:
			get_telegraph().warn_circle(points[i], stats.body_radius * 1.6, _left, data.color)


func _jump() -> void:
	NeonFx.ring(global_position, data.color, 90.0)
	var target: Vector2 = get_target().global_position
	if _destination.distance_to(target) < SAFE_LANDING:
		_destination = clamp_to_arena(target + target.direction_to(_destination + Vector2(0.0, -1.0)) * SAFE_LANDING, data.arena_margin)
	global_position = _destination
	var slot: int = 0
	for point: Vector2 in _get_ritual_points():
		if slot < CLONES and point.distance_to(_destination) > 60.0:
			var clone: BossPart = _clones[slot]
			clone.health = oracle_data().clone_health
			clone.position = point - global_position
			clone.set_active(phase >= 1)
			slot += 1
	NeonFx.ring(global_position, data.color, 90.0)
	_jump_left = oracle_data().jump_interval / get_tempo()
	_pause()


func _place_mirrors() -> void:
	var stats: OracleData = oracle_data()
	for i: int in MAX_MIRRORS:
		var angle: float = _mirror_angle
		if phase >= 2:
			angle += TAU * float(i) / float(MAX_MIRRORS)
		else:
			angle += deg_to_rad(stats.mirror_offset_degrees) * (-1.0 if i % 2 == 0 else 1.0)
		_mirrors[i].position = Vector2.from_angle(angle) * stats.mirror_distance


func _on_body_hit(_part: BossPart, amount: int) -> void:
	apply_damage(amount)


func _on_clone_hit(clone: BossPart, amount: int) -> void:
	clone.health -= amount
	if clone.health <= 0 and clone.is_active:
		clone.set_active(false)
		NeonFx.explosion(clone.global_position, data.color, 30.0)


## The mirror gives the shot back and cracks a little.
func _on_mirror_hit(mirror: BossPart, amount: int) -> void:
	var index: int = _mirrors.find(mirror)
	if not is_fighting or not mirror.is_active:
		return
	if _mirror_wait[index] <= 0.0 and get_target() != null and _projectiles != null:
		var stats: OracleData = oracle_data()
		_mirror_wait[index] = stats.reflect_interval
		var direction: Vector2 = mirror.global_position.direction_to(get_target().global_position)
		_projectiles.fire(mirror.global_position + direction * mirror.radius, direction, data.projectile_speed * stats.reflect_speed,
				data.projectile_damage, data.projectile_lifetime, REFLECT_COLOR, false, data.id)
		Sfx.play_at(&"oracle_reflect", mirror.global_position)
	mirror.health -= amount
	if mirror.health <= 0:
		mirror.set_active(false)
		NeonFx.explosion(mirror.global_position, data.color, 26.0)
		Sfx.play_at(&"mirror_shatter", mirror.global_position)


func _on_phase_started(_new_phase: int) -> void:
	if is_fighting:
		_raise_mirrors()
		_jump_left = 0.0


## Threat 5, "Eclipse": a circle of orbs closes on the place where the ship was;
## the way out is the gap that the warning leaves open.
func _threat_attack() -> void:
	var center: Vector2 = get_target().global_position
	var gap: float = randf() * TAU
	for i: int in ECLIPSE_ORBS:
		var angle: float = gap + deg_to_rad(ECLIPSE_GAP_DEGREES) * 0.5 \
				+ (TAU - deg_to_rad(ECLIPSE_GAP_DEGREES)) * float(i) / float(ECLIPSE_ORBS - 1)
		var from: Vector2 = center + Vector2.from_angle(angle) * ECLIPSE_RADIUS
		get_hazards().add_blast(from, 16.0, 1.2, Balance.HULL_UNIT, REFLECT_COLOR, _on_eclipse_orb.bind(center))


func _on_eclipse_orb(from: Vector2, center: Vector2) -> void:
	fire_bullet(from, from.direction_to(center), 0.75)


func _on_defeated() -> void:
	for part: BossPart in [_body] + _mirrors + _clones:
		part.set_active(false)


func _draw() -> void:
	if is_fighting and _art != null:
		var charging: bool = attack == Attack.LITANY_WINDUP
		var bob := Vector2(0.0, sin(_age * 2.0) * 4.0)
		for clone: BossPart in get_active_clones():
			_art.draw_at(self, clone.position + bob, 0.0, BossSprites.tint(clone.is_flashing(), charging))
		# Only the real one has a shadow.
		draw_set_transform(Vector2(0.0, 74.0), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 46.0, Color(0.0, 0.0, 0.0, 0.6))
		draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 40, Color(data.color, 0.55), 2.5)
		draw_set_transform(Vector2.ZERO)
		var fade: float = clampf(_left / 0.4, 0.25, 1.0) if attack == Attack.JUMP_WINDUP else 1.0
		var tint: Color = BossSprites.tint(_body.is_flashing(), charging)
		_art.draw_at(self, bob, 0.0, Color(tint, fade))
		for mirror: BossPart in _mirrors:
			if mirror.is_active and _mirror_art != null:
				_mirror_art.draw_at(self, mirror.position, mirror.position.angle(), BossSprites.tint(mirror.is_flashing()))
				var worn: float = 1.0 - float(mirror.health) / float(oracle_data().mirror_health)
				if worn > 0.3:
					var side: Vector2 = mirror.position.normalized().orthogonal() * 16.0
					draw_polyline([mirror.position - side, mirror.position + Vector2(4.0, -3.0), mirror.position + side * worn], Color(0.05, 0.0, 0.1), 2.0)
	super()
