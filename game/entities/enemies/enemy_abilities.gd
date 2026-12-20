class_name EnemyAbilities
extends RefCounted
## Abilities an Enemy gets from its data: shields that recharge, dropping
## enemies, healing, card jamming and energy drain, lifetime, phasing,
## linked fences and trails, and the front guard. State lives on the Enemy (`e`).

## The enemy that uses these abilities.
var e: Enemy


func _init(enemy: Enemy) -> void:
	e = enemy


func update(delta: float) -> void:
	var data: EnemyData = e.data
	if e._hazard_cooldown > 0.0:
		e._hazard_cooldown -= delta
	if data.phases():
		update_phase(delta)
	if data.links():
		update_link(delta)
	if data.leaves_trail():
		update_trail()
	if e._fire_boost_left > 0.0:
		e._fire_boost_left -= delta
		if e._fire_boost_left <= 0.0:
			e._fire_boost = 1.0
		e.queue_redraw()
	if e._boost_flash > 0.0:
		e._boost_flash -= delta
		e.queue_redraw()
	if e._guard_flash > 0.0:
		e._guard_flash -= delta
		e.queue_redraw()
	if data.shield_max > 0 and e.shield < data.shield_max:
		e._shield_wait -= delta
		if e._shield_wait <= 0.0:
			e._shield_progress += data.shield_regen_rate * delta
			if e._shield_progress >= 1.0:
				var gained: int = int(e._shield_progress)
				e._shield_progress -= float(gained)
				e.shield = mini(data.shield_max, e.shield + gained)
				e.queue_redraw()
	if data.spawns_enemies() and (data.spawn_limit == 0 or e._spawned < data.spawn_limit):
		e._spawn_timer -= delta
		if e._spawn_timer <= 0.0:
			e._spawn_timer += data.spawn_interval
			var count: int = data.spawn_count
			if data.spawn_limit > 0:
				count = mini(count, data.spawn_limit - e._spawned)
			e._spawned += count
			e.spawn_requested.emit(data.spawn_enemy, count, e.global_position)
		if data.look == EnemyData.Look.POD and e._spawn_timer <= Enemy.SPAWN_WARN_TIME:
			e.queue_redraw()  # Tubes glow before a launch.
	if data.heals():
		e._heal_timer -= delta
		if e._heal_timer <= 0.0:
			e._heal_timer += data.heal_interval
			e._heal_flash = Enemy.HEAL_FLASH_TIME
			e.heal_requested.emit(e, e.global_position, data.heal_radius, data.heal_amount)
		if e._heal_flash > 0.0:
			e._heal_flash -= delta
			e.queue_redraw()
	if data.jams_cards() or data.drains_energy():
		tick_card_attacks(delta)
	if data.lifetime > 0.0:
		e._life_left -= delta
		if e._life_left <= Enemy.MINE_WARN_TIME or data.look == EnemyData.Look.MINE:
			e.queue_redraw()
		if e._life_left <= 0.0:
			e._die(false)


## Front guard: the ship is within guard_degrees of where it faces.
func is_guarded() -> bool:
	if not is_instance_valid(e._target):
		return false
	var to_target: Vector2 = e.global_position.direction_to(e._target.global_position)
	return Vector2.from_angle(e.rotation).dot(to_target) >= e._guard_cos


## Phasers: solid for phase_solid_time, ghost for phase_ghost_time. A ghost
## leaves the enemies layer, so bullets and homing never see it.
func update_phase(delta: float) -> void:
	e._phase_timer -= delta
	if e._is_ghost and e._phase_timer <= Enemy.PHASE_WARN_TIME:
		e.queue_redraw()  # Flickers before turning solid.
	if e._phase_timer > 0.0:
		return
	set_ghost(not e._is_ghost)


func set_ghost(value: bool) -> void:
	e._is_ghost = value
	e._phase_timer = e.data.phase_ghost_time if value else e.data.phase_solid_time
	e._ghost_speed = e.data.phase_ghost_speed if value else 1.0
	e._speed_scale = e._base_speed_scale * e._speed_factor * e._ghost_speed
	e.set_deferred(&"collision_layer", 0 if value else Enemy.ENEMY_LAYER)
	e.queue_redraw()


## Linkers: find a free partner of the same type, keep apart from it and hurt
## the target where the fence between them crosses it.
func update_link(delta: float) -> void:
	if e._partner == null:
		e._link_search -= delta
		if e._link_search <= 0.0:
			e._link_search = Enemy.LINK_SEARCH_INTERVAL
			find_partner()
		return
	var offset: Vector2 = e._partner.global_position - e.global_position
	var distance: float = offset.length()
	if distance > e.data.link_range * Enemy.LINK_BREAK_FACTOR:
		unlink()
		return
	if distance < e.data.link_spacing and distance > 0.0:
		e.global_position = e._movement.clamp_to_bounds(e.global_position - offset / distance * e.data.speed * 0.6 * e._speed_scale * delta)
	if e.get_instance_id() < e._partner.get_instance_id():
		# One of the pair owns the fence: it checks hits and draws it.
		e._weapons.hurt_if_near_segment(e.global_position, e._partner.global_position, Enemy.LINK_WIDTH * 0.5, e.data.link_damage)
		e.queue_redraw()


func find_partner() -> void:
	var best: Enemy = null
	var best_distance: float = e.data.link_range * e.data.link_range
	for other: Enemy in Enemy._linkers:
		if other == e or other._partner != null or other.data != e.data:
			continue
		var distance: float = e.global_position.distance_squared_to(other.global_position)
		if distance <= best_distance:
			best = other
			best_distance = distance
	if best != null:
		e._partner = best
		best._partner = e
		e.queue_redraw()
		best.queue_redraw()


func unlink() -> void:
	var partner: Enemy = e._partner
	if partner != null:
		partner._partner = null
		partner._link_search = Enemy.LINK_SEARCH_INTERVAL
		partner.queue_redraw()
		e._partner = null
	e._link_search = Enemy.LINK_SEARCH_INTERVAL
	e.queue_redraw()


## Tracers: lays a point every TRAIL_STEP pixels, forgets old ones and
## hurts the target where the trail crosses it.
func update_trail() -> void:
	var points: PackedVector2Array = e._trail_points
	if points.is_empty() or points[points.size() - 1].distance_squared_to(e.global_position) >= Enemy.TRAIL_STEP * Enemy.TRAIL_STEP:
		lay_trail_point()
	var expire: float = e._age - e.data.trail_duration
	var old: int = 0
	while old < e._trail_times.size() and e._trail_times[old] < expire:
		old += 1
	if old > 0:
		e._trail_points = e._trail_points.slice(old)
		e._trail_times = e._trail_times.slice(old)
	e.queue_redraw()
	if e._hazard_cooldown > 0.0:
		return
	# The whole trail is behind it: a target further than its length is safe.
	var reach: float = e.data.speed * e._speed_scale * e.data.trail_duration + Enemy.TRAIL_WIDTH + Enemy.TARGET_RADIUS
	if e.global_position.distance_squared_to(e._target.global_position) > reach * reach:
		return
	# The newest segments are right behind the body: skip them, contact covers it.
	for i: int in e._trail_points.size() - 2:
		if e._weapons.hurt_if_near_segment(e._trail_points[i], e._trail_points[i + 1], Enemy.TRAIL_WIDTH * 0.5, e.data.trail_damage):
			break


func lay_trail_point() -> void:
	if e.data.leaves_trail():
		e._trail_points.append(e.global_position)
		e._trail_times.append(e._age)


## Jammers lock a random card; siphons drain energy. Both only work near the ship.
func tick_card_attacks(delta: float) -> void:
	if not is_instance_valid(e._target):
		return
	var hand: CardHand = e.get_tree().get_first_node_in_group(&"card_hand") as CardHand
	if hand == null:
		return
	var data: EnemyData = e.data
	var distance: float = e.global_position.distance_to(e._target.global_position)
	if data.drains_energy() and distance <= data.drain_range:
		hand.add_energy(-data.drain_rate * delta)
	if data.jams_cards():
		e._jam_timer -= delta
		if e._jam_timer <= 0.0 and distance <= data.jam_range:
			e._jam_timer = data.jam_interval
			var free: Array[int] = []
			for slot: int in hand.hand_size:
				if slot < hand.hand.size() and hand.hand[slot] != null and not hand.is_slot_jammed(slot):
					free.append(slot)
			if not free.is_empty():
				hand.jam_slot(free[randi() % free.size()], data.jam_seconds)
		elif e._jam_timer <= 0.0:
			e._jam_timer = 0.2
