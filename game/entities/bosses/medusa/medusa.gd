class_name Medusa
extends StagedBoss
## Medusa de Nebulosa. Pulse: rings that grow with a way through. Lightning:
## circles in a row under each tentacle. Fog clouds drain card energy and, in
## the last phase, a ring that hits also jams a card.

var reveal_left: float = 0.0
## Growing rings: {center, radius, gap (angle), hit}. Global.
var pulses: Array[Dictionary] = []
var clouds: PackedVector2Array = PackedVector2Array()

var _carry: float = 0.0
## Lightning on show: {points, left}. Global.
var _bolts: Array[Dictionary] = []


func medusa_data() -> MedusaData:
	return data as MedusaData


func is_hidden() -> bool:
	return reveal_left <= 0.0


func _on_fight_started() -> void:
	super()
	reveal_left = medusa_data().reveal_time
	for i: int in medusa_data().clouds:
		clouds.append(global_position + Vector2.from_angle(TAU * float(i) / float(medusa_data().clouds)) * 420.0)


func _on_body_hit(_part: BossPart, amount: int) -> void:
	if not is_hidden():
		apply_damage(amount)
		return
	_carry += float(amount) * medusa_data().hidden_damage
	var whole: int = floori(_carry)
	_carry -= float(whole)
	apply_damage(whole)


func _fight(delta: float) -> void:
	reveal_left -= delta
	_update_pulses(delta)
	_update_clouds(delta)
	for i: int in range(_bolts.size() - 1, -1, -1):
		_bolts[i].left -= delta
		if _bolts[i].left <= 0.0:
			_bolts.remove_at(i)
	super(delta)


func _next_attack() -> float:
	if phase >= 1 and attacks % 2 == 0:
		return _lightning()
	return _pulse()


func _pulse() -> float:
	var waves: int = 3 if phase == 0 else 4
	charging = true
	get_telegraph().warn_circle(global_position, staged().body_radius + 50.0, 0.9, data.color)
	var gap: float = to_ship().angle() + randf_range(-0.7, 0.7)
	after(0.9, func() -> void:
		charging = false
		reveal_left = medusa_data().reveal_time)
	for i: int in waves:
		# From one ring to the next the gap moves less than the ship can.
		var angle: float = gap + float(i) * (0.35 if phase == 0 else 0.5)
		after(0.9 + float(i) * 0.95, func() -> void: _add_pulse(angle))
	return 0.9 + float(waves) * 0.95


func _add_pulse(gap: float) -> void:
	pulses.append({center = global_position, radius = staged().body_radius, gap = gap, hit = false})


func _update_pulses(delta: float) -> void:
	var half_gap: float = deg_to_rad(medusa_data().pulse_gap_degrees) * 0.5
	for i: int in range(pulses.size() - 1, -1, -1):
		var pulse: Dictionary = pulses[i]
		var before: float = pulse.radius
		pulse.radius += medusa_data().pulse_speed * delta
		var away: Vector2 = ship_position() - (pulse.center as Vector2)
		var crosses: bool = away.length() > before - 14.0 and away.length() < pulse.radius + 14.0
		if crosses and not pulse.hit and absf(angle_difference(away.angle(), pulse.gap)) > half_gap:
			pulse.hit = true
			hurt_target(Balance.HULL_UNIT)
			if is_last_phase():
				_jam_card()
		if pulse.radius > medusa_data().pulse_reach:
			pulses.remove_at(i)


func _jam_card() -> void:
	var hand: CardHand = get_tree().get_first_node_in_group(&"card_hand") as CardHand
	if hand == null:
		return
	for slot: int in hand.hand_size:
		if slot < hand.hand.size() and hand.hand[slot] != null and not hand.is_slot_jammed(slot):
			hand.jam_slot(slot, medusa_data().jam_seconds)
			return


## Three tentacles that strike at once; the middle one goes for the ship.
func _lightning() -> float:
	var windup: float = medusa_data().lightning_windup
	var rounds: int = 1 + phase
	for turn: int in rounds:
		after(float(turn) * 0.8, func() -> void:
			var way: Vector2 = to_ship()
			Sfx.play_at(&"medusa_lightning", global_position)
			for arm: int in [-1, 0, 1]:
				_strike(way.rotated(float(arm) * 0.6), windup))
	return windup + float(rounds - 1) * 0.8


func _strike(way: Vector2, windup: float) -> void:
	var points := PackedVector2Array([global_position])
	for step: int in 6:
		var spot: Vector2 = global_position + way * (120.0 + 95.0 * float(step)) + way.orthogonal() * randf_range(-26.0, 26.0)
		points.append(spot)
		get_hazards().add_blast(spot, 46.0, windup + float(step) * 0.05, Balance.HULL_UNIT, data.color)
	after(windup, func() -> void: _bolts.append({points = points, left = 0.3}))


func _update_clouds(delta: float) -> void:
	var inside: bool = false
	for i: int in clouds.size():
		# They circle her slowly and lean toward the ship.
		var goal: Vector2 = global_position.lerp(ship_position(), 0.45) + Vector2.from_angle(age * 0.22 + TAU * float(i) / float(clouds.size())) * 340.0
		clouds[i] = clamp_to_arena(clouds[i].move_toward(goal, 60.0 * delta), 40.0)
		inside = inside or clouds[i].distance_to(ship_position()) < medusa_data().cloud_radius
	if inside:
		var hand: CardHand = get_tree().get_first_node_in_group(&"card_hand") as CardHand
		if hand != null:
			hand.add_energy(-medusa_data().energy_drain * delta)


func _get_tint() -> Color:
	var tint: Color = super()
	if is_hidden():
		tint.a = 0.34 + 0.08 * sin(age * 3.0)
	return tint


func _draw_under() -> void:
	for cloud: Vector2 in clouds:
		_draw_fog(cloud - global_position, medusa_data().cloud_radius, 0.13)
	if is_hidden():
		_draw_fog(Vector2.ZERO, staged().body_radius * 2.1, 0.12)


## Round puffs that turn; the edge puffs mark where it starts.
func _draw_fog(at: Vector2, radius: float, alpha: float) -> void:
	for step: int in 3:
		draw_circle(at, radius * (0.86 - 0.2 * float(step)), Color(0.5, 0.24, 0.8, alpha))
	for ring: int in 2:
		var count: int = 11 - ring * 4
		for i: int in count:
			var angle: float = TAU * float(i) / float(count) + age * (0.16 if ring == 0 else -0.22)
			draw_circle(at + Vector2.from_angle(angle) * radius * (0.72 - 0.34 * float(ring)), radius * 0.28, Color(0.62, 0.32, 0.9, alpha * 0.6))


func _draw_over() -> void:
	var half_gap: float = deg_to_rad(medusa_data().pulse_gap_degrees) * 0.5
	for pulse: Dictionary in pulses:
		var at: Vector2 = (pulse.center as Vector2) - global_position
		var from: float = pulse.gap + half_gap
		var fade: float = 1.0 - 0.6 * float(pulse.radius) / medusa_data().pulse_reach
		draw_arc(at, pulse.radius, from, from + TAU - half_gap * 2.0, 72, Color(data.projectile_color, 0.3 * fade), 22.0)
		draw_arc(at, pulse.radius, from, from + TAU - half_gap * 2.0, 72, Color(1.0, 0.86, 0.97, fade), 6.0)
	for bolt: Dictionary in _bolts:
		var line := PackedVector2Array()
		for point: Vector2 in bolt.points:
			line.append(point - global_position)
		draw_polyline(line, Color(1.0, 0.6, 0.9, 0.5), 14.0)
		draw_polyline(line, Color(1.0, 0.95, 1.0), 5.0)
