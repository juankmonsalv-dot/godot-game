class_name EchoBoss
extends Boss
## El Eco: a build that won an earlier run (EchoBuild). It flies around the ship
## like a pilot would, shoots bursts of its own bullets or beams, and from phase
## 2 uses its ship's ability. The items it carries circle around it.
## See EchoBossData for its limits and EchoShot for the bullet items it can use.

enum Weapon { PAUSE, WINDUP, BURST }

const GHOST_STEP: float = 0.07
const GHOSTS: int = 4
const SHOWN_ITEMS: int = 6
const ITEM_RADIUS: float = 72.0
const MAX_MINES: int = 6
const MAX_FIRES: int = 5
const DRONE_SHOTS: int = 4
## Turn between the three cuts of the threat attack.
const CUT_STEP_DEGREES: float = 16.0
## Abilities (ShipAbility.id) it plays as a straight ram.
const RAMS: Array[StringName] = [&"dash", &"charge"]
## Abilities it plays as a blast around itself.
const BLASTS: Array[StringName] = [&"shockwave", &"purge"]
## Abilities that make it shoot faster for a while.
const FRENZIES: Array[StringName] = [&"overcharge", &"blood_pact"]

var build: EchoBuild
var weapon: Weapon = Weapon.PAUSE
## Damage the shield still blocks.
var shield: int = 0
## The ability it is announcing or doing (empty = none).
var casting: StringName = &""

var _body: BossPart
var _angle: float = 0.0
var _velocity := Vector2.ZERO
var _side: float = 1.0
var _side_left: float = 0.0
var _left: float = 0.0
var _fire_left: float = 0.0
var _weave: float = 1.0
var _ability_left: float = 0.0
var _cast_left: float = 0.0
var _ram_direction := Vector2.ZERO
var _ram_left: float = 0.0
var _phased_left: float = 0.0
var _frenzy_left: float = 0.0
var _drone_left: float = 0.0
var _shield_max: int = 0
## Beams of the current burst, global: [start, end].
var _beams: Array[PackedVector2Array] = []
var _beams_on: bool = false
var _ghosts: Array[Vector3] = []
var _ghost_left: float = 0.0
var _time: float = 0.0
var _items: Array[ItemData] = []
var _art: PixelShipArt


func echo_data() -> EchoBossData:
	return data as EchoBossData


func setup(boss_data: BossData, target: Node2D, projectiles: EnemyProjectilePool, bounds: Rect2) -> void:
	build = (boss_data as EchoBossData).build
	if build == null:
		build = _copy_target(target)
	super(boss_data, target, projectiles, bounds)


## Fights without a saved build (Test panel, sandbox): the ship in front of it.
func _copy_target(target: Node2D) -> EchoBuild:
	var player: Player = target as Player
	if player == null:
		return EchoBuild.new()
	var owned: Array[StringName] = []
	var ship: ShipData = null
	if player.is_inside_tree():
		for node: Node in player.get_parent().get_children():
			if node is ItemInventory:
				owned = (node as ItemInventory).get_owned_ids()
		var game: Node = player.get_node_or_null(^"/root/Game")
		ship = game.get(&"selected_ship") as ShipData if game != null else null
	return EchoBuild.capture(ship, player, owned)


func _get_max_health() -> int:
	# EchoVault.make_boss() already counted the build it was given.
	return data.max_health if echo_data().build != null else echo_data().get_health_for(build)


func _get_intro_radius() -> float:
	return 80.0


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = EchoSkin.get_art(build.design, echo_data().skin_radius, data.edge_color, echo_data().look)
	_items = build.get_items().slice(0, SHOWN_ITEMS)
	_body = BossPart.new()
	_body.radius = echo_data().body_radius
	_body.contact_damage = data.contact_damage
	_body.color = data.color
	_body.hit.connect(_on_body_hit)
	add_child(_body)
	_shield_max = roundi(float(max_health) * echo_data().shield_ratio * float(mini(build.shield / Balance.HULL_UNIT, echo_data().max_shield_points)))


func _on_fight_started() -> void:
	_body.set_active(true)
	_left = 0.6
	_ability_left = echo_data().ability_interval * 0.4
	_drone_left = 3.0
	shield = _shield_max
	_angle = (get_target().global_position - global_position).angle() if get_target() != null else 0.0


func _on_phase_started(_new_phase: int) -> void:
	if is_fighting:
		shield = _shield_max
		NeonFx.ring(global_position, data.color, 120.0)


func _on_defeated() -> void:
	_beams.clear()
	_body.set_active(false)


func _fight(delta: float) -> void:
	_time += delta
	_phased_left = maxf(0.0, _phased_left - delta)
	_frenzy_left = maxf(0.0, _frenzy_left - delta)
	_body.shielded = _phased_left > 0.0
	_fly(delta)
	_update_ability(delta)
	if casting == &"" and _ram_left <= 0.0:
		_update_weapon(delta)
	if build.drones:
		_update_drones(delta)
	_record_ghosts(delta)
	queue_redraw()


# --- Flight ---------------------------------------------------------------

func _fly(delta: float) -> void:
	var ship: Vector2 = get_target().global_position
	if _ram_left > 0.0:
		_ram_left -= delta
		global_position = clamp_to_arena(global_position + _ram_direction * echo_data().dash_speed * delta, data.arena_margin)
		if _ram_left <= 0.0:
			_end_ram()
		return
	if weapon != Weapon.PAUSE and build.laser:
		_velocity = Vector2.ZERO  # holds still from the warning until the beams end
		return
	_side_left -= delta
	if _side_left <= 0.0:
		_side_left = randf_range(1.8, 3.2)
		_side = -_side
	var away: Vector2 = global_position - ship
	if away.is_zero_approx():
		away = Vector2.UP
	var goal: Vector2 = clamp_to_arena(ship + away.normalized().rotated(_side * 0.6) * echo_data().distance, data.arena_margin)
	var agility: float = clampf(build.move_speed / 260.0, 0.85, 1.35)
	var top: float = echo_data().speed * agility * sqrt(get_tempo()) * (0.35 if casting != &"" else 1.0)
	_velocity = _velocity.lerp((goal - global_position).limit_length(1.0) * top, minf(1.0, 3.0 * delta))
	global_position = clamp_to_arena(global_position + _velocity * delta, data.arena_margin)
	_angle = lerp_angle(_angle, (ship - global_position).angle(), minf(1.0, 7.0 * delta))


func _record_ghosts(delta: float) -> void:
	_ghost_left -= delta
	if _ghost_left > 0.0:
		return
	_ghost_left = GHOST_STEP
	_ghosts.append(Vector3(global_position.x, global_position.y, _angle))
	if _ghosts.size() > GHOSTS * 2:
		_ghosts.pop_front()


# --- Weapon ---------------------------------------------------------------

func _update_weapon(delta: float) -> void:
	var stats: EchoBossData = echo_data()
	_left -= delta
	match weapon:
		Weapon.PAUSE:
			if _left <= 0.0:
				weapon = Weapon.WINDUP
				_left = (stats.beam_windup if build.laser else stats.burst_windup) / sqrt(get_tempo())
				_warn_burst()
		Weapon.WINDUP:
			if _left <= 0.0:
				weapon = Weapon.BURST
				_left = stats.beam_time if build.laser else stats.burst_time
				_fire_left = 0.0
				if build.laser:
					_fire_beams()
				elif build.charged:
					_shoot(1.35)
					_fire_left = 1.0 / get_fire_rate()
		Weapon.BURST:
			if build.laser:
				_burn_with_beams()
			else:
				_fire_left -= delta
				if _fire_left <= 0.0:
					_fire_left += 1.0 / get_fire_rate()
					_shoot()
			if _left <= 0.0:
				weapon = Weapon.PAUSE
				_beams.clear()
				_beams_on = false
				_left = lerpf(stats.pause_range.x, stats.pause_range.y, build.get_strength()) / get_tempo()


func _warn_burst() -> void:
	if not build.laser:
		var spread: float = clampf(build.spread_degrees * float(get_fan() - 1) + 14.0, 20.0, 150.0)
		get_telegraph().warn_cone(global_position, Vector2.from_angle(_angle), spread, 260.0, _left, data.projectile_color)
		return
	_aim_beams()
	for beam: PackedVector2Array in _beams:
		get_telegraph().warn_line(beam[0], beam[1], echo_data().beam_width, _left, data.projectile_color)


## Volleys per second, held back so the bullets per second stay under the limit.
func get_fire_rate() -> float:
	var stats: EchoBossData = echo_data()
	var rate: float = clampf(build.attack_speed * stats.fire_rate_ratio, 1.0, stats.max_fire_rate)
	if _frenzy_left > 0.0:
		rate *= 1.5
	return minf(rate, stats.max_bullets_per_second / float(get_volley_size()))


func get_fan() -> int:
	return clampi(build.count, 1, echo_data().max_bullets)


func get_barrels() -> int:
	return clampi(build.barrels, 1, maxi(1, echo_data().max_bullets / get_fan()))


func get_volley_size() -> int:
	return get_fan() * get_barrels() + (1 if build.rear_shot else 0)


## One volley with the build's barrels, fan and rear shot.
func _shoot(speed_multiplier: float = 1.0) -> void:
	var forward := Vector2.from_angle(_angle)
	var barrels: int = get_barrels()
	var fan: int = get_fan()
	# The fan never opens past 150 degrees, so there is always a way around it.
	var step: float = deg_to_rad(minf(build.spread_degrees, 150.0 / float(maxi(1, fan - 1))))
	for barrel: int in barrels:
		var origin: Vector2 = global_position + forward * echo_data().body_radius \
				+ forward.orthogonal() * 18.0 * (float(barrel) - float(barrels - 1) * 0.5)
		for i: int in fan:
			_fire(origin, forward.rotated(step * (float(i) - float(fan - 1) * 0.5)), speed_multiplier)
	if build.rear_shot:
		_fire(global_position - forward * echo_data().body_radius, -forward, speed_multiplier)


## A bullet with the build's bullet items.
func _fire(from: Vector2, direction: Vector2, speed_multiplier: float) -> void:
	if _projectiles == null:
		return
	var bullet: EnemyProjectile = _projectiles.fire(from, direction, data.projectile_speed * speed_multiplier,
			echo_data().get_hit_damage(build), data.projectile_lifetime, data.projectile_color, build.pierce > 0, data.id)
	if bullet == null:
		return
	bullet.behavior = EchoShot.new(self, build, _weave)
	_weave = -_weave
	Sfx.play_variant_at(&"boss_shot", data.id, from)


## A small bullet without items (fragments, mitosis): never makes more.
func fire_plain(from: Vector2, direction: Vector2, speed_multiplier: float, lifetime: float) -> void:
	if _projectiles != null:
		_projectiles.fire(from, direction, data.projectile_speed * speed_multiplier, data.projectile_damage,
				lifetime, data.projectile_color, false, data.id)


## A bullet that ended as a mine: a marked blast.
func leave_mine(at: Vector2, is_large: bool) -> void:
	if get_hazards().get_blast_count() < MAX_MINES:
		get_hazards().add_blast(at, 95.0 if is_large else 65.0, 0.9, data.projectile_damage, data.projectile_color)


func leave_fire(at: Vector2) -> void:
	if get_hazards().get_pool_count() < MAX_FIRES:
		get_hazards().add_pool(at, 42.0, 2.5, data.projectile_damage, Color(1.0, 0.45, 0.15))


func _update_drones(delta: float) -> void:
	_drone_left -= delta
	if _drone_left > 0.0:
		return
	_drone_left = 4.5 / get_tempo()
	_launch_drones(DRONE_SHOTS)


func _launch_drones(count: int) -> void:
	if _projectiles == null:
		return
	var seeker := EchoBuild.new()
	seeker.homing = EchoShot.HOMING_DEGREES
	for i: int in count:
		var direction := Vector2.from_angle(_angle + TAU * (float(i) + 0.5) / float(count))
		var bullet: EnemyProjectile = _projectiles.fire(global_position + direction * 40.0, direction, data.projectile_speed * 0.8,
				data.projectile_damage, data.projectile_lifetime, data.projectile_color, false, data.id)
		if bullet != null:
			bullet.behavior = EchoShot.new(self, seeker)


# --- Beams ----------------------------------------------------------------

func _aim_beams() -> void:
	_beams.clear()
	var total: int = mini(echo_data().max_beams, build.count * build.barrels)
	var step: float = deg_to_rad(clampf(maxf(build.spread_degrees, 12.0), 12.0, 40.0))
	for i: int in total:
		_add_beam(_angle + step * (float(i) - float(total - 1) * 0.5))
	if build.rear_shot:
		_add_beam(_angle + PI)


func _add_beam(angle: float) -> void:
	var direction := Vector2.from_angle(angle)
	_beams.append(PackedVector2Array([global_position + direction * echo_data().body_radius,
			global_position + direction * echo_data().beam_length]))


func _fire_beams() -> void:
	_beams_on = true
	Sfx.play_variant_at(&"boss_shot", data.id, global_position)


func _burn_with_beams() -> void:
	var ship: Vector2 = get_target().global_position
	for beam: PackedVector2Array in _beams:
		if Geometry2D.get_closest_point_to_segment(ship, beam[0], beam[1]).distance_to(ship) < echo_data().beam_width * 0.5 + 8.0:
			hurt_target(echo_data().get_hit_damage(build))
			return


# --- Ability --------------------------------------------------------------

func _update_ability(delta: float) -> void:
	if phase < 1 or _ram_left > 0.0:
		return
	if casting != &"":
		_cast_left -= delta
		if _cast_left <= 0.0:
			var ability: StringName = casting
			casting = &""
			_do_ability(ability)
		return
	_ability_left -= delta
	if _ability_left > 0.0 or weapon != Weapon.PAUSE:
		return
	_ability_left = echo_data().ability_interval / get_tempo()
	_start_ability()


func _start_ability() -> void:
	casting = build.ability if build.ability != &"" else &"dash"
	_cast_left = echo_data().ability_windup
	var ship: Vector2 = get_target().global_position
	if RAMS.has(casting):
		_ram_direction = (ship - global_position).normalized() if ship != global_position else Vector2.RIGHT
		var reach: Vector2 = _ram_direction * _get_ram_length()
		get_telegraph().warn_line(global_position, global_position + reach, echo_data().body_radius * 2.0, _cast_left, data.color)
	elif not BLASTS.has(casting):
		get_telegraph().warn_circle(global_position, 80.0, _cast_left, data.color)


func _get_ram_length() -> float:
	return 760.0 if casting == &"charge" else 560.0


func _do_ability(ability: StringName) -> void:
	NeonFx.ring(global_position, data.color, 110.0)
	if RAMS.has(ability):
		_ram_left = (760.0 if ability == &"charge" else 560.0) / echo_data().dash_speed
		return
	if BLASTS.has(ability):
		get_hazards().add_blast(global_position, echo_data().blast_radius, 0.7, data.projectile_damage, data.color,
				_on_purge if ability == &"purge" else Callable())
		return
	if FRENZIES.has(ability):
		_frenzy_left = 3.5
		return
	match ability:
		&"decoy_jump":
			var ship: Vector2 = get_target().global_position
			_ghosts.clear()
			global_position = clamp_to_arena(ship + (ship - global_position).limit_length(420.0), data.arena_margin)
			_angle = (ship - global_position).angle()
			NeonFx.ring(global_position, data.color, 110.0)
		&"dive":
			_launch_drones(DRONE_SHOTS * 2)
		_:  # phase, and any ability added later
			_phased_left = 1.6
			fire_ring(global_position, 14, _angle, 0.8)


## Threat 5 and up: a cut at the ship that echoes twice, each one later and
## turned a little further.
func _threat_attack() -> void:
	var from: Vector2 = global_position
	var aim: Vector2 = from.direction_to(get_target().global_position)
	for i: int in 3:
		var direction: Vector2 = aim.rotated(deg_to_rad(CUT_STEP_DEGREES) * float(i) * _side)
		get_hazards().add_beam(from, from + direction * echo_data().beam_length, 44.0, 1.0 + 0.4 * float(i),
				data.projectile_damage, data.projectile_color)


func _end_ram() -> void:
	_velocity = Vector2.ZERO
	if build.ability == &"charge":
		fire_ring(global_position, 12, _angle, 0.8)


func _on_purge(center: Vector2) -> void:
	if is_fighting:
		fire_ring(center, 16, _angle, 0.8)


# --- Damage ---------------------------------------------------------------

func _on_body_hit(_part: BossPart, amount: int) -> void:
	if not is_fighting:
		return
	if shield > 0:
		shield = maxi(0, shield - amount)
		if shield == 0:
			NeonFx.explosion(global_position, data.color, 40.0)
			Sfx.play_at(&"shield_break", global_position)
		return
	apply_damage(amount)


# --- Drawing --------------------------------------------------------------

func _draw() -> void:
	if is_fighting and _art != null:
		_draw_beams()
		for i: int in range(0, _ghosts.size(), 2):
			var alpha: float = 0.1 + 0.22 * float(i) / float(GHOSTS * 2)
			_art.draw_at(self, Vector2(_ghosts[i].x, _ghosts[i].y) - global_position, _ghosts[i].z, Color(data.color, alpha))
		var tint: Color = BossSprites.tint(_body.is_flashing(), weapon == Weapon.WINDUP or casting != &"")
		_art.draw_at(self, Vector2.ZERO, _angle, Color(tint, 0.35) if _phased_left > 0.0 else tint)
		for i: int in _items.size():
			var at := Vector2.from_angle(_time * 0.7 + TAU * float(i) / float(_items.size())) * ITEM_RADIUS
			draw_circle(at, 15.0, Color(0.05, 0.03, 0.08, 0.75))
			draw_arc(at, 15.0, 0.0, TAU, 20, Color(_items[i].get_rarity_color(), 0.9), 1.5)
			ItemIcon.draw_item(self, _items[i], at, 24.0)
		if shield > 0:
			var part: float = float(shield) / float(maxi(1, _shield_max))
			draw_arc(Vector2.ZERO, 50.0, -PI * 0.5, -PI * 0.5 + TAU * part, 40, Color(1.0, 0.95, 0.7, 0.9), 4.0)
	super()


func _draw_beams() -> void:
	if not _beams_on:
		return
	var width: float = echo_data().beam_width
	for beam: PackedVector2Array in _beams:
		var from: Vector2 = beam[0] - global_position
		var to: Vector2 = beam[1] - global_position
		draw_line(from, to, Color(data.projectile_color, 0.35), width)
		draw_line(from, to, data.projectile_color, width * 0.55)
		draw_line(from, to, Color(1.6, 1.5, 1.2), width * 0.2)
