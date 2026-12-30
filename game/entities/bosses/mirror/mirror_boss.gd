class_name MirrorBoss
extends Boss
## Doble Espejo. Both copies share the boss's health; the second one appears in
## phase 3. It reads the ship's weapon through Player.get_projectile_stats(), so
## the stronger the build, the harder the fight. See MirrorBossData.

const TRAIL_STEP: float = 0.05
const CARD_SIZE := Vector2(34.0, 46.0)
const GHOSTS: int = 3
const CUT_SPREAD_DEGREES: float = 28.0
const CUT_LENGTH: float = 1500.0

enum Weapon { PAUSE, WINDUP, BURST }

var weapon: Weapon = Weapon.PAUSE
## The card it is about to play, or null.
var shown_card: CardData

var _bodies: Array[BossPart] = []
var _angles: PackedFloat32Array = [0.0, 0.0]
## Where the ship was, newest last, one sample every TRAIL_STEP.
var _trail := PackedVector2Array()
var _trail_left: float = 0.0
var _left: float = 0.0
var _fire_left: float = 0.0
var _card_left: float = 0.0
var _card_windup_left: float = 0.0
var _shard_health: int = 0
var _heals_used: int = 0
var _ghosts: Array[Dictionary] = []
var _art: PixelShipArt


func mirror_data() -> MirrorBossData:
	return data as MirrorBossData


func get_active_bodies() -> Array[BossPart]:
	return _bodies.filter(func(part: BossPart) -> bool: return part.is_active)


func _get_intro_radius() -> float:
	return 75.0


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = MirrorSkin.get_art(_get_ship_design(), mirror_data().skin_radius, data.edge_color)
	for i: int in 2:
		var part := BossPart.new()
		part.radius = mirror_data().body_radius
		part.contact_damage = data.contact_damage
		part.color = data.color
		part.hit.connect(_on_body_hit)
		add_child(part)
		_bodies.append(part)
	_shard_health = roundi(float(max_health) * (1.0 - mirror_data().shard_step))


func _get_ship_design() -> StringName:
	var ship: ShipBody = get_target().get_node_or_null(^"Body") as ShipBody if get_target() != null else null
	return ship.design if ship != null else &"player"


func _on_fight_started() -> void:
	_bodies[0].set_active(true)
	_card_left = mirror_data().card_interval * 0.4
	_left = mirror_data().burst_pause


func _fight(delta: float) -> void:
	_record_trail(delta)
	for i: int in _bodies.size():
		if _bodies[i].is_active:
			_fly(i, delta)
	_update_weapon(delta)
	_update_card(delta)
	queue_redraw()


func _record_trail(delta: float) -> void:
	_trail_left -= delta
	if _trail_left > 0.0:
		return
	_trail_left += TRAIL_STEP
	_trail.append(get_target().global_position)
	var longest: int = ceili(mirror_data().delay * 2.0 / TRAIL_STEP) + 1
	if _trail.size() > longest:
		_trail.remove_at(0)
	_ghosts.append({at = _bodies[0].global_position, angle = _angles[0]})
	if _ghosts.size() > GHOSTS * 3:
		_ghosts.pop_front()


## The ship's position `delay` (or twice that) ago, pushed out of its way.
func _get_goal(index: int) -> Vector2:
	var back: int = roundi(mirror_data().delay * float(index + 1) / TRAIL_STEP)
	var goal: Vector2 = _trail[maxi(0, _trail.size() - 1 - back)] if not _trail.is_empty() else global_position
	var ship: Vector2 = get_target().global_position
	if goal.distance_to(ship) < mirror_data().keep_away:
		var away: Vector2 = _bodies[index].global_position - ship
		if away.is_zero_approx():
			away = Vector2.UP
		# The second copy keeps to the other side.
		if index == 1:
			away = ship - _bodies[0].global_position
		goal = ship + away.normalized() * mirror_data().keep_away
	return clamp_to_arena(goal, data.arena_margin)


func _fly(index: int, delta: float) -> void:
	var body: BossPart = _bodies[index]
	var goal: Vector2 = _get_goal(index)
	var gap: float = body.global_position.distance_to(goal)
	var step: float = minf(mirror_data().speed * sqrt(get_tempo()), gap * 5.0) * delta
	var next: Vector2 = body.global_position.move_toward(goal, step)
	if index == 0:
		# The boss node travels with the first copy; the second one stays where it is.
		var other: Vector2 = _bodies[1].global_position
		global_position = next
		_bodies[1].global_position = other
	else:
		body.global_position = next
	var aim: float = (get_target().global_position - next).angle()
	_angles[index] = lerp_angle(_angles[index], aim, minf(1.0, 8.0 * delta))


func _update_weapon(delta: float) -> void:
	var stats: MirrorBossData = mirror_data()
	_left -= delta
	match weapon:
		Weapon.PAUSE:
			if _left <= 0.0:
				weapon = Weapon.WINDUP
				_left = stats.burst_windup / sqrt(get_tempo())
				for i: int in _bodies.size():
					if _bodies[i].is_active:
						get_telegraph().warn_cone(_bodies[i].global_position, Vector2.from_angle(_angles[i]), 24.0, 260.0, _left, data.projectile_color)
		Weapon.WINDUP:
			if _left <= 0.0:
				weapon = Weapon.BURST
				_left = stats.burst_time
				_fire_left = 0.0
		Weapon.BURST:
			_fire_left -= delta
			if _fire_left <= 0.0:
				_fire_left += 1.0 / _get_fire_rate()
				for i: int in _bodies.size():
					if _bodies[i].is_active:
						_shoot_like_ship(i)
			if _left <= 0.0:
				weapon = Weapon.PAUSE
				_left = stats.burst_pause / get_tempo()


func _get_fire_rate() -> float:
	var player: Player = get_target() as Player
	var rate: float = player.attack_speed if player != null else 4.0
	return clampf(rate * mirror_data().fire_rate_ratio, 1.0, mirror_data().max_fire_rate)


## The ship's volley: same barrels, fan and rear shot, up to max_bullets.
func _shoot_like_ship(index: int) -> void:
	var player: Player = get_target() as Player
	var stats: ProjectileStats = player.get_projectile_stats() if player != null else ProjectileStats.new()
	var aim: float = _angles[index]
	var forward := Vector2.from_angle(aim)
	var left: int = mirror_data().max_bullets
	var barrels: int = maxi(1, stats.barrels)
	var fan: int = maxi(1, stats.count)
	var step: float = deg_to_rad(stats.spread_degrees)
	for barrel: int in barrels:
		var origin: Vector2 = _bodies[index].global_position + forward * mirror_data().body_radius \
				+ forward.orthogonal() * 18.0 * (float(barrel) - float(barrels - 1) * 0.5)
		for i: int in fan:
			if left <= 0:
				return
			left -= 1
			fire_bullet(origin, forward.rotated(step * (float(i) - float(fan - 1) * 0.5)))
	if stats.rear_shot:
		fire_bullet(_bodies[index].global_position, -forward)


func _update_card(delta: float) -> void:
	if phase < 1:
		return
	if shown_card != null:
		_card_windup_left -= delta
		if _card_windup_left <= 0.0:
			_play_card(shown_card)
			shown_card = null
		return
	_card_left -= delta
	if _card_left > 0.0:
		return
	_card_left = mirror_data().card_interval / get_tempo()
	shown_card = _pick_card()
	if shown_card != null:
		_card_windup_left = mirror_data().card_windup
		get_telegraph().warn_circle(global_position, 70.0, _card_windup_left, data.color)


## A card of the player's hand, or null when it is empty.
func _pick_card() -> CardData:
	var hand: CardHand = get_tree().get_first_node_in_group(&"card_hand") as CardHand
	if hand == null:
		return null
	var cards: Array[CardData] = hand.hand.filter(func(card: CardData) -> bool: return card != null)
	return cards.pick_random() if not cards.is_empty() else null


## Its own version of the card: defense mends the glass, movement jumps to the
## other side of the ship and everything else (also defense, once its heals run
## out) bursts into bullets.
func _play_card(card: CardData) -> void:
	NeonFx.ring(global_position, data.color, 110.0)
	match card.card_type:
		CardData.CardType.DEFENSE when _heals_used < mirror_data().max_card_heals:
			_heals_used += 1
			health = mini(max_health, health + roundi(float(max_health) * mirror_data().card_heal))
			health_changed.emit(health, max_health)
		CardData.CardType.MOVEMENT:
			var ship: Vector2 = get_target().global_position
			global_position = clamp_to_arena(ship + (ship - global_position).limit_length(420.0), data.arena_margin)
			_ghosts.clear()
		_:
			fire_ring(global_position, mirror_data().card_ring, _angles[0], 0.85)


func _on_body_hit(part: BossPart, amount: int) -> void:
	if not is_fighting or not part.is_active:
		return
	apply_damage(amount)
	if is_fighting and health <= _shard_health:
		_shard_health = health - roundi(float(max_health) * mirror_data().shard_step)
		fire_ring(part.global_position, mirror_data().shard_count, randf() * TAU, 0.7)
		Sfx.play_at(&"mirror_shatter", part.global_position)


func _on_phase_started(new_phase: int) -> void:
	if not is_fighting or new_phase != 2:
		return
	_bodies[1].position = Vector2.from_angle(_angles[0]).orthogonal() * 60.0
	_angles[1] = _angles[0]
	_bodies[1].set_active(true)
	NeonFx.explosion(global_position, data.color, 50.0)


## Threat 5, "Corte de cristal": each copy throws three beams, the middle one at
## the ship; with two copies they cross.
func _threat_attack() -> void:
	for body: BossPart in get_active_bodies():
		var from: Vector2 = body.global_position
		var aim: Vector2 = from.direction_to(get_target().global_position)
		for i: int in 3:
			var direction: Vector2 = aim.rotated(deg_to_rad(CUT_SPREAD_DEGREES) * float(i - 1))
			get_hazards().add_beam(from, from + direction * CUT_LENGTH, 44.0, 1.0, Balance.HULL_UNIT, data.projectile_color)


func _on_defeated() -> void:
	for body: BossPart in _bodies:
		body.set_active(false)


func _draw() -> void:
	if is_fighting and _art != null:
		for i: int in range(0, _ghosts.size(), 3):
			var alpha: float = 0.12 + 0.1 * float(i) / float(GHOSTS)
			_art.draw_at(self, _ghosts[i].at - global_position, _ghosts[i].angle, Color(data.color, alpha))
		for i: int in _bodies.size():
			if _bodies[i].is_active:
				_art.draw_at(self, _bodies[i].position, _angles[i], BossSprites.tint(_bodies[i].is_flashing(), weapon == Weapon.WINDUP))
		if shown_card != null:
			_draw_card()
	super()


## The card it copied, floating over it, with the card's name.
func _draw_card() -> void:
	var at := Vector2(0.0, -96.0)
	var rect := Rect2(at - CARD_SIZE * 0.5, CARD_SIZE)
	draw_rect(rect.grow(3.0), Color(0.05, 0.02, 0.09, 0.95))
	draw_rect(rect, Color(data.color.darkened(0.55), 0.95))
	draw_rect(rect, data.color, false, 2.0)
	for i: int in 3:
		draw_rect(Rect2(rect.position + Vector2(6.0, 8.0 + 11.0 * i), Vector2(22.0 - 6.0 * i, 5.0)), data.color.lightened(0.4))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, at + Vector2(-90.0, -32.0), shown_card.display_name, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 15, Color.WHITE)
