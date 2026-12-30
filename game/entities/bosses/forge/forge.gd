class_name Forge
extends Boss
## Forja Titán. Parts: the furnace (body) and two belts. Belts count for the
## boss's health and never come back; the second one starts in phase 2.
## See ForgeData for the attacks.

enum Attack { PAUSE, HAMMER_WINDUP, HAMMER_DOWN }

## Where things sit on the sprite (local units).
const HAND := Vector2(-62.0, 58.0)
const FURNACE := Vector2(0.0, -19.0)
const BELT_OFFSET := Vector2(92.0, 14.0)
const BELT_RADIUS: float = 24.0
const TURRET_OFFSET := Vector2(165.0, 14.0)
const HAMMER_FALL: float = 0.28
const SLAG_COLOR := Color(1.0, 0.45, 0.12)
const HAMMERING_BLOWS: int = 4
const HAMMERING_RADIUS: float = 105.0

var attack: Attack = Attack.PAUSE
var hammer_target: Vector2 = Vector2.ZERO

var _body: BossPart
var _belts: Array[BossPart] = []
var _belt_left: PackedFloat32Array = [0.0, 0.0]
var _belt_broken: Array[bool] = [false, false]
var _left: float = 0.0
var _open_left: float = 0.0
var _waves_left: int = 0
var _wave_left: float = 0.0
var _hammer_position: Vector2 = Vector2.ZERO
var _extra_damage: float = 0.0
var _next: int = 0
var _age: float = 0.0
var _art: PixelShipArt
var _hammer_art: PixelShipArt
var _belt_art: PixelShipArt


func forge_data() -> ForgeData:
	return data as ForgeData


func get_body() -> BossPart:
	return _body


func get_belts() -> Array[BossPart]:
	return _belts


func is_open() -> bool:
	return _open_left > 0.0


## How much a hit on the furnace is multiplied by right now.
func get_furnace_damage() -> float:
	if is_open():
		return forge_data().open_damage
	return forge_data().last_phase_damage if phase >= 2 else 1.0


func _get_intro_radius() -> float:
	return 120.0


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = BossSprites.get_art(&"forge", data.edge_color)
	_hammer_art = BossSprites.get_art(&"forge_hammer", data.edge_color)
	_belt_art = BossSprites.get_art(&"forge_belt", data.edge_color)
	_body = _new_part(forge_data().body_radius, data.contact_damage)
	for side: float in [-1.0, 1.0]:
		var belt: BossPart = _new_part(BELT_RADIUS, 0)
		belt.position = BELT_OFFSET * Vector2(side, 1.0)
		belt.health = forge_data().belt_health
		_belts.append(belt)
	_hammer_position = global_position + HAND


func _new_part(part_radius: float, contact: int) -> BossPart:
	var part := BossPart.new()
	part.radius = part_radius
	part.contact_damage = contact
	part.color = data.color
	part.hit.connect(_on_part_hit)
	add_child(part)
	return part


func _on_fight_started() -> void:
	_body.set_active(true)
	_start_belt(0)
	_pause()


func _start_belt(index: int) -> void:
	_belts[index].set_active(true)
	_belt_left[index] = forge_data().belt_interval * 0.35


func _fight(delta: float) -> void:
	var stats: ForgeData = forge_data()
	_age += delta
	_left -= delta
	_open_left -= delta
	match attack:
		Attack.PAUSE:
			_walk(delta)
			_hammer_position = _hammer_position.lerp(global_position + HAND, minf(1.0, 9.0 * delta))
			if _left <= 0.0:
				_start_next_attack()
		Attack.HAMMER_WINDUP:
			var above: Vector2 = hammer_target + Vector2(0.0, -170.0)
			if _left > HAMMER_FALL:
				_hammer_position = _hammer_position.lerp(above, minf(1.0, 6.0 * delta))
			else:
				_hammer_position = above.lerp(hammer_target, clampf(1.0 - _left / HAMMER_FALL, 0.0, 1.0))
			if _left <= 0.0:
				_land_hammer()
		Attack.HAMMER_DOWN:
			_wave_left -= delta
			if _waves_left > 0 and _wave_left <= 0.0:
				_fire_wave()
			if _left <= 0.0:
				_pause()
	_run_belts(delta)
	queue_redraw()


func _walk(delta: float) -> void:
	var to_target: Vector2 = get_target().global_position - global_position
	if to_target.length() > forge_data().preferred_distance:
		global_position = clamp_to_arena(global_position + to_target.normalized() * forge_data().speed * get_tempo() * delta, data.arena_margin)


func _pause() -> void:
	attack = Attack.PAUSE
	_left = forge_data().attack_pause / get_tempo()


## Hammer, then slag (phase 2) or a fan from the open furnace (phase 3).
func _start_next_attack() -> void:
	_next += 1
	if phase >= 1 and _next % 2 == 0:
		if phase >= 2 and _next % 4 == 0:
			_fire_furnace()
		else:
			_pour_slag()
		_pause()
		return
	attack = Attack.HAMMER_WINDUP
	hammer_target = clamp_to_arena(get_target().global_position, 30.0)
	_left = forge_data().hammer_windup / sqrt(get_tempo())
	get_telegraph().warn_circle(hammer_target, forge_data().hammer_radius, _left, Color(1.0, 0.25, 0.2))


func _land_hammer() -> void:
	var stats: ForgeData = forge_data()
	attack = Attack.HAMMER_DOWN
	_hammer_position = hammer_target
	_open_left = stats.open_time
	_left = stats.open_time / get_tempo()
	_waves_left = stats.wave_count
	_wave_left = 0.0
	Sfx.play_at(&"forge_hammer", hammer_target)
	NeonFx.explosion(hammer_target, data.color, stats.hammer_radius * 0.6)
	NeonFx.shake(0.6)
	hurt_target_near(hammer_target, stats.hammer_radius, stats.hammer_damage)


## A ring of sparks from the edge of the blow; the next one fills its gaps.
func _fire_wave() -> void:
	var stats: ForgeData = forge_data()
	var step: float = TAU / float(stats.wave_bullets)
	var shift: float = step * 0.5 * float(_waves_left % 2)
	for i: int in stats.wave_bullets:
		var direction := Vector2.from_angle(shift + step * float(i))
		fire_bullet(hammer_target + direction * stats.hammer_radius * 0.6, direction)
	_waves_left -= 1
	_wave_left = stats.wave_delay


## Puddles between the furnace and the ship, the last one on the ship.
func _pour_slag() -> void:
	var stats: ForgeData = forge_data()
	var from: Vector2 = global_position + FURNACE
	var to: Vector2 = get_target().global_position
	for i: int in stats.slag_count:
		var center: Vector2 = from.lerp(to, float(i + 1) / float(stats.slag_count))
		center += Vector2.from_angle(randf() * TAU) * 24.0
		get_hazards().add_blast(clamp_to_arena(center, 20.0), stats.slag_radius, stats.slag_windup + 0.15 * i,
				stats.slag_damage, SLAG_COLOR, _on_slag_landed)


func _on_slag_landed(center: Vector2) -> void:
	get_hazards().add_pool(center, forge_data().slag_radius, forge_data().slag_time, forge_data().slag_damage, SLAG_COLOR)


func _fire_furnace() -> void:
	var from: Vector2 = global_position + FURNACE
	fire_fan(from, from.direction_to(get_target().global_position), forge_data().fan_count, forge_data().fan_spread_degrees, 1.15)


func _run_belts(delta: float) -> void:
	var stats: ForgeData = forge_data()
	for i: int in _belts.size():
		if not _belts[i].is_active:
			continue
		_belt_left[i] -= delta * get_tempo()
		if _belt_left[i] > 0.0:
			continue
		if stats.turret_enemy == null or count_minions() >= stats.turret_limit:
			_belt_left[i] = 1.0
			continue
		_belt_left[i] = stats.belt_interval
		var exit: Vector2 = global_position + TURRET_OFFSET * Vector2(-1.0 if i == 0 else 1.0, 1.0)
		get_telegraph().warn_circle(exit, 30.0, 0.4, data.color)
		minions_requested.emit(stats.turret_enemy, 1, exit)


func _on_part_hit(part: BossPart, amount: int) -> void:
	if not is_fighting or not part.is_active:
		return
	if part == _body:
		# Whole numbers only: the fraction waits for the next hit.
		_extra_damage += float(amount) * get_furnace_damage()
		var whole: int = int(_extra_damage)
		_extra_damage -= float(whole)
		apply_damage(whole)
		return
	part.health -= amount
	if part.health <= 0:
		_belt_broken[_belts.find(part)] = true
		part.set_active(false)
		NeonFx.explosion(part.global_position, data.color, 40.0)
	apply_damage(amount)


func _on_phase_started(new_phase: int) -> void:
	if is_fighting and new_phase == 1:
		_start_belt(1)


## Threat 5, "Martilleo": four sparks of the hammer chase the ship, each one
## marked where the ship is when the one before lands.
func _threat_attack() -> void:
	_mark_strike(HAMMERING_BLOWS)


func _mark_strike(left: int) -> void:
	var center: Vector2 = clamp_to_arena(get_target().global_position, 30.0)
	get_hazards().add_blast(center, HAMMERING_RADIUS, 0.75, Balance.HULL_UNIT, SLAG_COLOR, _on_strike_landed.bind(left - 1))


func _on_strike_landed(center: Vector2, left: int) -> void:
	Sfx.play_at(&"forge_hammer", center)
	fire_ring(center, 6, randf() * TAU, 0.7)
	if left > 0 and is_fighting and get_target() != null:
		_mark_strike(left)


func _on_defeated() -> void:
	_body.set_active(false)
	for belt: BossPart in _belts:
		belt.set_active(false)


func _draw() -> void:
	if is_fighting and _art != null:
		for i: int in _belts.size():
			_draw_belt(i)
		_art.draw_at(self, Vector2.ZERO, 0.0, BossSprites.tint(_body.is_flashing()))
		if is_open() or phase >= 2:
			var pulse: float = 0.5 + 0.5 * sin(_age * 14.0)
			draw_circle(FURNACE, 30.0 + 5.0 * pulse, Color(1.0, 0.75, 0.3, 0.35))
			draw_circle(FURNACE, 17.0, Color(2.4, 2.0, 1.3))
		if _hammer_art != null:
			var head: Vector2 = _hammer_position - global_position
			if attack == Attack.HAMMER_WINDUP:
				# It flies on its own: two burners push it up and then down.
				var flame: float = 14.0 + 5.0 * sin(_age * 40.0)
				var way: float = 1.0 if _left > HAMMER_FALL else -1.0
				for side: float in [-12.0, 12.0]:
					var base: Vector2 = head + Vector2(side, 22.0 * way)
					draw_colored_polygon([base + Vector2(-6.0, 0.0), base + Vector2(6.0, 0.0), base + Vector2(0.0, flame * way)], Color(2.0, 1.0, 0.3))
			_hammer_art.draw_at(self, head, 0.0, BossSprites.tint(false, attack == Attack.HAMMER_WINDUP))
	super()


func _draw_belt(index: int) -> void:
	if _belt_art == null:
		return
	var belt: BossPart = _belts[index]
	var angle: float = PI if index == 0 else 0.0
	if belt.is_active:
		_belt_art.draw_at(self, belt.position, angle, BossSprites.tint(belt.is_flashing()))
		var t: float = 1.0 - clampf(_belt_left[index] / forge_data().belt_interval, 0.0, 1.0)
		var side: float = -1.0 if index == 0 else 1.0
		draw_circle(belt.position + Vector2(side * lerpf(-22.0, 22.0, t), 0.0), 6.0, data.color)
	elif _belt_broken[index]:
		_belt_art.draw_at(self, belt.position, angle + 0.25, Color(0.3, 0.27, 0.27))
		draw_circle(belt.position, 4.0 + 1.5 * sin(_age * 7.0), Color(1.0, 0.4, 0.1))
	else:
		_belt_art.draw_at(self, belt.position, angle, Color(0.55, 0.55, 0.6))
