class_name Orbital
extends StagedBoss
## Sierpe Orbital. Every chain is a leader that steers plus gears that follow its
## trail. The node itself rides on the head, so area damage and the minimap find it.

class Chain:
	var parts: Array[BossPart] = []
	## Where the leader has been, newest first, one point every TRAIL_STEP pixels.
	var trail: PackedVector2Array = PackedVector2Array()
	var place: Vector2 = Vector2.ZERO
	var angle: float = 0.0

const TRAIL_STEP: float = 6.0

var chains: Array[Chain] = []
var broken: int = 0

var _segments: Array[BossPart] = []
var _segment_arts: Array[PixelShipArt] = []
## Seconds each gear keeps glowing before and after its shot.
var _glow: Dictionary = {}
var _dash_left: float = 0.0
var _hold_left: float = 0.0
var _coil_left: float = 0.0


func orbital_data() -> OrbitalData:
	return data as OrbitalData


func get_segments() -> Array[BossPart]:
	return _segments.filter(func(part: BossPart) -> bool: return part.is_active)


func is_head_open() -> bool:
	return broken >= orbital_data().breaks_to_open_head or is_last_phase()


func get_map_positions() -> PackedVector2Array:
	var places := PackedVector2Array()
	for chain: Chain in chains:
		places.append(chain.place)
	return places if not places.is_empty() else super()


func _build() -> void:
	super()
	var stats: OrbitalData = orbital_data()
	for id: StringName in [&"orbital_steel", &"orbital_bronze"]:
		_segment_arts.append(BossSprites.get_art(id, data.edge_color))
	for i: int in stats.segments:
		var part: BossPart = new_part(stats.segment_radius, 1, _on_segment_hit)
		part.health = stats.segment_health
		_segments.append(part)
	var chain := Chain.new()
	chain.parts.append(body)
	chain.parts.append_array(_segments)
	chain.place = global_position
	chain.angle = PI * 0.5
	for i: int in ceili(stats.spacing * float(stats.segments + 1) / TRAIL_STEP):
		# It comes in already curled, so no gear starts outside the arena.
		var turn: float = float(i) * TRAIL_STEP / 110.0
		chain.trail.append(global_position + Vector2(cos(turn) - 1.0, -sin(turn)) * 110.0)
	chains.append(chain)


func _on_fight_started() -> void:
	super()
	for part: BossPart in _segments:
		part.set_active(true)
	_move(0.0)


func _on_segment_hit(part: BossPart, amount: int) -> void:
	var counted: int = mini(amount, part.health)
	part.health -= amount
	if part.health <= 0 and part.is_active:
		_break_segment(part)
	apply_damage(counted)


## The gears behind the broken one leave on their own.
func _break_segment(part: BossPart) -> void:
	part.set_active(false)
	broken += 1
	NeonFx.explosion(part.global_position, data.color, 40.0)
	for chain: Chain in chains.duplicate():
		var index: int = chain.parts.find(part)
		if index < 0:
			continue
		var tail := Chain.new()
		tail.parts = chain.parts.slice(index + 1)
		chain.parts = chain.parts.slice(0, index)
		if not tail.parts.is_empty():
			tail.place = tail.parts[0].global_position
			tail.trail = chain.trail.slice(mini(int(orbital_data().spacing * float(index + 1) / TRAIL_STEP), chain.trail.size() - 1))
			tail.angle = chain.angle + randf_range(-1.5, 1.5)
			chains.append(tail)
		if chain.parts.is_empty():
			chains.erase(chain)
	if broken == orbital_data().breaks_to_open_head:
		NeonFx.ring(body.global_position, data.color, 90.0)


func _next_attack() -> float:
	var kind: int = attacks % (3 if phase >= 2 else 2)
	if kind == 1:
		return _broadside()
	return _coil() if kind == 2 else _charge()


## A wave of side shots, from the head to the tail.
func _broadside() -> float:
	var stats: OrbitalData = orbital_data()
	Sfx.play_at(&"orbital_broadside", global_position)
	var longest: int = 0
	for chain: Chain in chains:
		longest = maxi(longest, chain.parts.size())
		for i: int in chain.parts.size():
			var part: BossPart = chain.parts[i]
			var delay: float = 0.55 + float(i) * stats.broadside_step
			after(delay - 0.5, func() -> void: _glow[part] = 0.6)
			for volley: int in 1 + phase:
				after(delay + float(volley) * 0.22, _fire_sides.bind(part))
	return 0.6 + float(longest) * stats.broadside_step + float(phase) * 0.22


func _fire_sides(part: BossPart) -> void:
	if part.is_active:
		for side: float in [-1.0, 1.0]:
			fire_bullet(part.global_position, Vector2.from_angle(part.rotation + side * PI * 0.5))


func _charge() -> float:
	var stats: OrbitalData = orbital_data()
	var windup: float = stats.charge_windup / sqrt(get_tempo())
	var head: Chain = chains[0]
	head.angle = (ship_position() - head.place).angle()
	_hold_left = windup
	charging = true
	get_telegraph().warn_line(head.place, head.place + Vector2.from_angle(head.angle) * stats.charge_speed * stats.charge_time,
			stats.body_radius * 2.0, windup, data.color)
	after(windup, func() -> void:
		charging = false
		_dash_left = stats.charge_time)
	return windup + stats.charge_time


## Circles the ship. The way out is behind the last gear.
func _coil() -> float:
	_coil_left = orbital_data().coil_time
	return _coil_left


func _move(delta: float) -> void:
	var stats: OrbitalData = orbital_data()
	_dash_left -= delta
	_hold_left -= delta
	_coil_left -= delta
	for part: BossPart in _glow.keys():
		_glow[part] -= delta
		if _glow[part] <= 0.0:
			_glow.erase(part)
	for i: int in chains.size():
		var chain: Chain = chains[i]
		var is_head: bool = chain.parts[0] == body
		var speed: float = stats.crawl_speed * get_tempo() * (1.0 if is_head else stats.loose_speed)
		if is_head and _hold_left > 0.0:
			speed = -26.0  # Pulls back before it leaps.
		elif is_head and _dash_left > 0.0:
			speed = stats.charge_speed
		else:
			_steer(chain, i, delta)
		_advance(chain, speed * delta)
	global_position = chains[0].place
	for chain: Chain in chains:
		for i: int in chain.parts.size():
			var part: BossPart = chain.parts[i]
			var at: int = mini(roundi(float(i) * stats.spacing / TRAIL_STEP), chain.trail.size() - 1)
			part.global_position = chain.place if i == 0 else chain.trail[at]
			part.rotation = chain.angle if i == 0 else (chain.trail[maxi(at - 3, 0)] - chain.trail[mini(at + 3, chain.trail.size() - 1)]).angle()
	body.shielded = not is_head_open()


func _steer(chain: Chain, index: int, delta: float) -> void:
	var goal: Vector2 = ship_position()
	var away: Vector2 = chain.place - goal
	var turn: float = orbital_data().turn_speed * get_tempo()
	if _coil_left > 0.0 and chain.parts[0] == body:
		goal += away.normalized().rotated(0.6) * orbital_data().coil_radius
		turn *= 2.5
	else:
		# Passes beside the ship instead of over it; every chain on its own side.
		goal += Vector2.from_angle(age * 0.5 + float(index) * 2.1) * 260.0
	chain.angle = rotate_toward(chain.angle, (goal - chain.place).angle(), turn * delta)


func _advance(chain: Chain, distance: float) -> void:
	var next: Vector2 = chain.place + Vector2.from_angle(chain.angle) * distance
	var inside: Vector2 = clamp_to_arena(next, 60.0)
	if inside != next:
		chain.angle = rotate_toward(chain.angle, (move_bounds.get_center() - inside).angle(), 0.12)
	chain.place = inside
	if distance < 0.0:
		return
	while chain.trail.is_empty() or chain.place.distance_to(chain.trail[0]) >= TRAIL_STEP:
		var last: Vector2 = chain.trail[0] if not chain.trail.is_empty() else chain.place
		chain.trail.insert(0, last.move_toward(chain.place, TRAIL_STEP))
		if last == chain.place:
			break
	var longest: int = ceili(orbital_data().spacing * float(chain.parts.size() + 1) / TRAIL_STEP)
	if chain.trail.size() > longest:
		chain.trail.resize(longest)


func _draw() -> void:
	if is_fighting and art != null:
		for chain: Chain in chains:
			for i: int in range(chain.parts.size() - 1, -1, -1):
				var part: BossPart = chain.parts[i]
				if part == body:
					continue
				if i > 0:
					draw_line(part.position, chain.parts[i - 1].position, Color(0.16, 0.19, 0.2), 9.0)
				var kind: int = _segments.find(part) % 2
				var spin: float = age * (2.0 if kind == 0 else -2.0)
				_segment_arts[kind].draw_at(self, part.position, spin, BossSprites.tint(part.is_flashing(), _glow.has(part)))
		art.draw_at(self, body.position, body.rotation, _get_tint())
		if body.shielded:
			draw_arc(body.position, body.radius + 12.0, 0.0, TAU, 40, Color(data.color, 0.75), 3.0)
	# The death rings of the base, without its sprite.
	if is_defeated:
		super()
