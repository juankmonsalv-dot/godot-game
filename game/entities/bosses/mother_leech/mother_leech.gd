class_name MotherLeech
extends Boss
## Sanguijuela madre. One big body that splits in two at every phase
## (1 → 2 → 4 bodies). The bodies share the boss health: each keeps its share
## and a split halves it. Each body charges along a glowing lane, and from time
## to time one of them glows and spits out small leeches.

const ACID_SPLASHES: int = 6
const ACID_RADIUS: float = 62.0
const ACID_COLOR := Color(0.62, 1.0, 0.2)

var _bodies: Array[LeechBody] = []
var _brood_left: float = 0.0
var _brooding_body: LeechBody
var _brood_windup_left: float = 0.0


func leech_data() -> MotherLeechData:
	return data as MotherLeechData


func get_active_bodies() -> Array[LeechBody]:
	var result: Array[LeechBody] = []
	for body: LeechBody in _bodies:
		if body.is_active:
			result.append(body)
	return result


## This node stays where the boss appeared; the bodies are what moves.
func get_map_positions() -> PackedVector2Array:
	var positions := PackedVector2Array()
	for body: LeechBody in get_active_bodies():
		positions.append(body.global_position)
	return positions if not positions.is_empty() else super()


func _get_intro_radius() -> float:
	return leech_data().body_radius * 1.4


func _build() -> void:
	# Enough bodies for every split, created now and reused.
	var count: int = 1 << (data.get_phase_count() - 1)
	for i: int in count:
		var body := LeechBody.new()
		body.name = &"Body%d" % i
		body.setup(self)
		body.hit.connect(_on_body_hit)
		add_child(body)
		_bodies.append(body)


func _on_fight_started() -> void:
	_bodies[0].spawn(global_position, 0, max_health, Vector2.ZERO)
	_brood_left = leech_data().brood_interval * 0.5


func _fight(delta: float) -> void:
	var target: Node2D = get_target()
	var active: Array[LeechBody] = get_active_bodies()
	for body: LeechBody in active:
		body.tick(delta, target)
	for i: int in active.size():
		for j: int in range(i + 1, active.size()):
			active[i].separate_from(active[j], delta)
	_update_brood(delta, active)


func _update_brood(delta: float, active: Array[LeechBody]) -> void:
	var stats: MotherLeechData = leech_data()
	if stats.brood_enemy == null or stats.brood_count <= 0:
		return
	if _brooding_body != null:
		if not _brooding_body.is_active:
			_brooding_body = null  # Killed while glowing: no brood.
			return
		_brood_windup_left -= delta
		if _brood_windup_left <= 0.0:
			_brooding_body.is_brooding = false
			minions_requested.emit(stats.brood_enemy, stats.brood_count, _brooding_body.global_position)
			_brooding_body = null
		return
	_brood_left -= delta
	if _brood_left > 0.0 or active.is_empty():
		return
	_brood_left = stats.brood_interval / get_tempo()
	var body: LeechBody = active.pick_random()
	if body.state != LeechBody.State.CHASE:
		_brood_left = 0.5  # Busy charging: try again shortly.
		return
	_brooding_body = body
	body.is_brooding = true
	_brood_windup_left = stats.brood_windup
	get_telegraph().warn_circle(body.global_position, body.radius * 2.2, stats.brood_windup, stats.brood_enemy.color)


func _on_body_hit(part: BossPart, amount: int) -> void:
	var body: LeechBody = part as LeechBody
	if not is_fighting or not body.is_active:
		return
	var dealt: int = mini(amount, body.health)
	body.health -= dealt
	if body.health <= 0:
		body.is_brooding = false
		body.set_active(false)
	apply_damage(dealt)


func _scale_parts(multiplier: float) -> int:
	if get_active_bodies().is_empty():
		return super(multiplier)  # the first body takes it all when the fight starts
	var total: int = 0
	for body: LeechBody in get_active_bodies():
		body.health = maxi(1, roundi(float(body.health) * multiplier))
		total += body.health
	return total


## Every body splits in two, halving its health.
func _on_phase_started(new_phase: int) -> void:
	if not is_fighting:
		return
	var stats: MotherLeechData = leech_data()
	for body: LeechBody in get_active_bodies():
		var twin: LeechBody = _get_free_body()
		var twin_health: int = body.health / 2
		if twin == null or twin_health <= 0:
			continue
		var keep: int = body.health - twin_health
		var side: Vector2 = Vector2.from_angle(body.rotation).orthogonal()
		var center: Vector2 = body.global_position
		body.reset_attack()
		body.is_brooding = false
		body.spawn(center + side * body.radius * 0.5, new_phase, keep, side * stats.split_push)
		twin.spawn(center - side * body.radius * 0.5, new_phase, twin_health, -side * stats.split_push)
		twin.rotation = body.rotation
		get_telegraph().warn_circle(center, body.radius * 2.5, 0.3, Color.WHITE)
	_brooding_body = null


## Threat 5, "Marea ácida": every body spits acid around the ship; each splash
## leaves a pool that burns for a while.
func _threat_attack() -> void:
	var ship: Vector2 = get_target().global_position
	var bodies: Array[LeechBody] = get_active_bodies()
	for i: int in ACID_SPLASHES:
		var center: Vector2 = ship
		if i > 0:
			center += Vector2.from_angle(TAU * float(i) / float(ACID_SPLASHES - 1) + randf() * 0.5) * randf_range(170.0, 260.0)
		get_hazards().add_blast(clamp_to_arena(center, 20.0), ACID_RADIUS, 1.1 + 0.12 * i, Balance.HULL_UNIT, ACID_COLOR, _on_acid_landed)
	for body: LeechBody in bodies:
		NeonFx.ring(body.global_position, ACID_COLOR, body.radius * 1.8)


func _on_acid_landed(center: Vector2) -> void:
	get_hazards().add_pool(center, ACID_RADIUS, 3.5, Balance.HULL_UNIT, ACID_COLOR)


func _on_defeated() -> void:
	for body: LeechBody in _bodies:
		body.set_active(false)


func _get_free_body() -> LeechBody:
	for body: LeechBody in _bodies:
		if not body.is_active:
			return body
	return null
