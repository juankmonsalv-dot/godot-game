class_name Singular
extends Boss
## Núcleo Singular, the boss of the secret stage. Loop: the rings line up their
## gaps and a spiral starts; then it drags the ship in and lets everything out.

enum Attack { PAUSE, ALIGN, SPIRAL, COLLAPSE, EJECT }

const CORE_GLOW := Color(1.0, 0.45, 0.85)

var attack: Attack = Attack.PAUSE

var _core: BossPart
var _outer: RingPart
var _inner: RingPart
var _left: float = 0.0
var _shot_left: float = 0.0
var _spiral_angle: float = 0.0
var _spiral_turn: float = 1.0
var _next_is_spiral: bool = true
var _ejections: int = 0
var _age: float = 0.0
var _core_art: PixelShipArt
var _outer_art: PixelShipArt
var _inner_art: PixelShipArt


func singular_data() -> SingularData:
	return data as SingularData


func get_core() -> BossPart:
	return _core


func get_outer_ring() -> RingPart:
	return _outer


func get_inner_ring() -> RingPart:
	return _inner


func _get_intro_radius() -> float:
	return singular_data().outer_radius


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var stats: SingularData = singular_data()
	_core_art = BossSprites.get_art(&"singular", data.edge_color)
	_outer_art = BossSprites.get_art(&"singular_outer", data.edge_color)
	_inner_art = BossSprites.get_art(&"singular_inner", data.edge_color)
	_core = BossPart.new()
	_core.radius = stats.core_radius
	_core.contact_damage = data.contact_damage
	_core.color = data.color
	_core.hit.connect(func(_part: BossPart, amount: int) -> void: apply_damage(amount))
	add_child(_core)
	_outer = _new_ring(stats.outer_radius, stats.outer_gaps, stats.outer_gap_degrees)
	_inner = _new_ring(stats.inner_radius, stats.inner_gaps, stats.inner_gap_degrees)


func _new_ring(ring_radius: float, gaps: int, gap_degrees: float) -> RingPart:
	var ring := RingPart.new()
	ring.contact_damage = data.contact_damage
	ring.color = data.color
	ring.build(ring_radius, singular_data().ring_thickness, gaps, gap_degrees)
	add_child(ring)
	return ring


func _on_fight_started() -> void:
	_core.set_active(true)
	_outer.set_active(true)
	_pause()


func _on_phase_started(new_phase: int) -> void:
	if not is_fighting:
		return
	if new_phase == 1:
		_inner.set_active(true)
		NeonFx.ring(global_position, data.color, singular_data().inner_radius)
	elif new_phase >= 2:
		for ring: RingPart in [_outer, _inner]:
			if ring.is_active:
				ring.set_active(false)
				NeonFx.explosion(global_position, data.color, ring.radius)


## Threat 5, "Fracturas": four beams tear space from the core, one at the ship.
## Between beams there is always room to stand.
func _threat_attack() -> void:
	var aim: float = global_position.angle_to_point(get_target().global_position)
	for i: int in 4:
		var way: Vector2 = Vector2.from_angle(aim + TAU * float(i) / 4.0)
		get_hazards().add_beam(global_position, global_position + way * 1600.0, 60.0, 1.3, Balance.HULL_UNIT, CORE_GLOW)


func _on_defeated() -> void:
	for part: BossPart in [_core, _outer, _inner]:
		part.set_active(false)


func _fight(delta: float) -> void:
	var stats: SingularData = singular_data()
	_age += delta
	_left -= delta
	match attack:
		Attack.PAUSE:
			if _left <= 0.0:
				if _next_is_spiral:
					_start_align()
				else:
					_start_collapse()
				_next_is_spiral = not _next_is_spiral
		Attack.ALIGN:
			if _left <= 0.0:
				attack = Attack.SPIRAL
				_left = stats.spiral_time
				_shot_left = 0.0
				_spiral_turn = -_spiral_turn
		Attack.SPIRAL:
			_shot_left -= delta
			while _shot_left <= 0.0:
				_shot_left += stats.spiral_interval / get_tempo()
				_spiral_angle += stats.spiral_step * _spiral_turn
				fire_ring(global_position, stats.spiral_arms, _spiral_angle)
			if _left <= 0.0:
				_pause()
		Attack.COLLAPSE:
			if _left <= 0.0:
				attack = Attack.EJECT
				_ejections = 0
				hurt_target_near(global_position, stats.eject_radius, stats.eject_damage)
				NeonFx.explosion(global_position, CORE_GLOW, stats.eject_radius * 0.7)
				Sfx.play(&"singular_eject")
		Attack.EJECT:
			if _left <= 0.0:
				# Each ring of bullets covers the gaps of the one before.
				var turn: float = PI / float(stats.eject_bullets) * float(_ejections % 2)
				fire_ring(global_position, stats.eject_bullets, turn)
				_ejections += 1
				_left = stats.eject_interval
				if _ejections > phase:
					_pause()
	_turn_rings(delta)
	_pull(delta)
	queue_redraw()


func _pause() -> void:
	attack = Attack.PAUSE
	_left = singular_data().attack_pause / get_tempo()


func _start_align() -> void:
	attack = Attack.ALIGN
	_left = singular_data().spiral_windup
	get_telegraph().warn_circle(global_position, singular_data().outer_radius + 30.0, _left, data.projectile_color)


func _start_collapse() -> void:
	attack = Attack.COLLAPSE
	_left = singular_data().collapse_time
	get_telegraph().warn_circle(global_position, singular_data().eject_radius, _left, data.color)
	Sfx.play(&"singular_collapse")


func _turn_rings(delta: float) -> void:
	var stats: SingularData = singular_data()
	match attack:
		Attack.ALIGN:
			var angle: float = global_position.angle_to_point(get_target().global_position)
			_outer.turn_gap_toward(angle, stats.align_speed * delta)
			_inner.turn_gap_toward(angle, stats.align_speed * delta)
		Attack.SPIRAL:
			_outer.rotation += stats.aligned_drift * _spiral_turn * delta
			_inner.rotation += stats.aligned_drift * _spiral_turn * delta
		_:
			_outer.rotation += stats.outer_speed * get_tempo() * delta
			_inner.rotation -= stats.inner_speed * get_tempo() * delta


## Drags the ship, never its bullets. Speed at a distance = strength / distance.
func get_pull_speed(distance: float) -> float:
	var stats: SingularData = singular_data()
	if attack == Attack.COLLAPSE:
		return minf(stats.collapse_strength / maxf(distance, 1.0), stats.collapse_max)
	return minf(stats.pull_strength / maxf(distance, 1.0), stats.pull_max)


func _pull(delta: float) -> void:
	var target: Node2D = get_target()
	var offset: Vector2 = global_position - target.global_position
	if offset.length() <= singular_data().core_radius:
		return
	var motion: Vector2 = offset.normalized() * get_pull_speed(offset.length()) * delta
	var body: PhysicsBody2D = target as PhysicsBody2D
	if body != null:
		body.move_and_collide(motion)  # Rocks and walls still hold the ship.
	else:
		target.global_position += motion


func _draw() -> void:
	if is_fighting and _core_art != null:
		_draw_disc()
		var charging: bool = attack == Attack.ALIGN
		if _inner.is_active:
			_inner_art.draw_at(self, Vector2.ZERO, _inner.rotation, BossSprites.tint(false, charging))
		if _outer.is_active:
			_outer_art.draw_at(self, Vector2.ZERO, _outer.rotation, BossSprites.tint(false, charging))
		_core_art.draw_at(self, Vector2.ZERO, 0.0, BossSprites.tint(_core.is_flashing(), attack == Attack.COLLAPSE))
	super()


## Light falling into the core: curved arms, faster and brighter in a collapse,
## and the circle that closes in while it drags the ship.
func _draw_disc() -> void:
	var stats: SingularData = singular_data()
	var collapsing: bool = attack == Attack.COLLAPSE
	var reach: float = stats.eject_radius if collapsing else stats.outer_radius * 1.15
	var spin: float = -_age * (3.4 if collapsing else 1.1)
	for arm: int in 4:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i: int in 15:
			var t: float = float(i) / 14.0
			points.append(Vector2.from_angle(spin + TAU * float(arm) / 4.0 + t * 2.6) * lerpf(stats.core_radius, reach, t))
			colors.append(Color(CORE_GLOW, (1.0 - t) * (0.75 if collapsing else 0.4)))
		draw_polyline_colors(points, colors, 5.0)
	if collapsing:
		var t: float = clampf(_left / stats.collapse_time, 0.0, 1.0)
		draw_arc(Vector2.ZERO, lerpf(stats.core_radius, stats.eject_radius * 2.2, t), 0.0, TAU, 64, Color(CORE_GLOW, 0.8 - 0.5 * t), 3.0)
