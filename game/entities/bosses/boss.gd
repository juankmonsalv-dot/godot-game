class_name Boss
extends Node2D
## Base for every boss: one big health pool split across its BossParts,
## phases at the BossData thresholds, an untouchable intro where it is about
## to appear, and a death burst. Subclasses build their parts and attacks.
## The WaveSpawner creates it, calls setup() and start(), and frees it when
## the wave is stopped. Once defeated it frees itself after the death burst.

signal health_changed(health: int, max_health: int)
## `phase` starts at 0 and grows by one at each threshold.
signal phase_changed(phase: int)
signal defeated(boss: Boss)
## Asks the spawner for regular enemies (they count for the wave).
signal minions_requested(enemy_data: EnemyData, count: int, center: Vector2)

const DEATH_TIME: float = 0.9
## Threat level 5: seconds from the start of the last phase to the boss's extra
## attack, and between one and the next.
const THREAT_ATTACK_FIRST: float = 2.0
const THREAT_ATTACK_INTERVAL: float = 7.0

var data: BossData
var health: int = 0
var max_health: int = 0
var phase: int = 0
## True once the intro ends and until it is defeated.
var is_fighting: bool = false
var is_defeated: bool = false
## Arena rect (global) the boss and its parts stay inside.
var move_bounds: Rect2 = Rect2()
## Items: every hit on the boss is multiplied by this (Matagigantes = 1.5).
## Fractions carry over between hits, so ×1.5 on 1-damage bullets alternates 1 and 2.
var damage_taken_multiplier: float = 1.0

var _target: Node2D
var _projectiles: EnemyProjectilePool
var _intro_left: float = 0.0
var _death_left: float = 0.0
var _telegraph: AttackTelegraph
var _damage_carry: float = 0.0
var _hazards: BossHazards
var _threat_attack_left: float = THREAT_ATTACK_FIRST


## Called by the spawner before the boss enters the tree.
func setup(boss_data: BossData, target: Node2D, projectiles: EnemyProjectilePool, bounds: Rect2) -> void:
	data = boss_data
	_target = target
	_projectiles = projectiles
	move_bounds = bounds
	max_health = _get_max_health()
	health = max_health


## Places the boss and starts the intro. Parts stay off until it ends.
func start(spawn_position: Vector2) -> void:
	global_position = spawn_position
	_telegraph = AttackTelegraph.new()
	_telegraph.name = &"Telegraph"
	add_child(_telegraph)
	_hazards = BossHazards.new()
	_hazards.name = &"Hazards"
	_hazards.setup(self)
	add_child(_hazards)
	_build()
	_intro_left = data.intro_time
	_telegraph.warn_circle(spawn_position, _get_intro_radius(), data.intro_time, data.color)
	health_changed.emit(health, max_health)
	if _intro_left <= 0.0:
		_begin_fight()


## Multiplies the total health and refills it (curses: Marca de cazador). Call it
## right after the boss appears, before the fight. Bosses whose parts add up to
## the total scale them in _scale_parts(), or the rest could never be removed.
func scale_max_health(factor: float) -> void:
	max_health = maxi(1, _scale_parts(factor))
	health = max_health
	health_changed.emit(health, max_health)


## Removes health and handles phases and defeat. Parts call this.
func apply_damage(amount: int) -> void:
	if not is_fighting or amount <= 0:
		return
	if damage_taken_multiplier != 1.0:
		_damage_carry += float(amount) * damage_taken_multiplier
		amount = int(_damage_carry)
		_damage_carry -= float(amount)
		if amount <= 0:
			return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	NeonFx.damage_number(self, amount)
	var new_phase: int = data.get_phase_for(health, max_health)
	while phase < new_phase and health > 0:
		phase += 1
		phase_changed.emit(phase)
		# Deferred: parts may turn on, and shapes cannot change mid-query.
		_on_phase_started.call_deferred(phase)
	if health <= 0:
		_defeat()


func get_tempo() -> float:
	return data.get_tempo(phase)


## New target (events can point the boss somewhere else).
func set_target(target: Node2D) -> void:
	_target = target


func get_target() -> Node2D:
	return _target if is_instance_valid(_target) else null


func get_telegraph() -> AttackTelegraph:
	return _telegraph


## Blasts and burning pools on the ground.
func get_hazards() -> BossHazards:
	return _hazards


## Hurts the target if it is within `radius` of `center`. Returns true if it was there.
func hurt_target_near(center: Vector2, radius: float, amount: int) -> bool:
	var target: Node2D = get_target()
	if target == null or target.global_position.distance_squared_to(center) > radius * radius:
		return false
	hurt_target(amount)
	return true


## Where the minimap draws the boss: one icon per point. Bosses whose bodies
## move apart from this node return the bodies instead.
func get_map_positions() -> PackedVector2Array:
	return PackedVector2Array([global_position])


## Every hit on the target that is not a bullet or a bump goes through here.
func hurt_target(amount: int) -> void:
	var target: Node2D = get_target()
	if target != null and amount > 0 and target.has_method(&"take_damage"):
		HitSource.mark(data.id)
		target.call(&"take_damage", amount)


## Enemies in play besides the boss (its minions and the floor's squads).
func count_minions() -> int:
	var spawner: WaveSpawner = get_parent() as WaveSpawner
	return maxi(0, spawner.alive_count - spawner.get_bosses().size()) if spawner != null else 0


func _process(delta: float) -> void:
	if is_defeated:
		_death_left -= delta
		queue_redraw()
		if _death_left <= 0.0:
			queue_free()
		return
	if _intro_left > 0.0:
		_intro_left -= delta
		if _intro_left <= 0.0:
			_begin_fight()


func _physics_process(delta: float) -> void:
	if is_fighting and get_target() != null:
		_fight(delta)
		_update_threat_attack(delta)


func _draw() -> void:
	if not is_defeated:
		return
	# Death burst: two neon rings that grow and fade.
	var t: float = 1.0 - _death_left / DEATH_TIME
	var color: Color = data.color
	color.a = 1.0 - t
	var size: float = _get_intro_radius()
	draw_arc(Vector2.ZERO, size * (0.5 + t * 2.5), 0.0, TAU, 48, color, 6.0 * (1.0 - t) + 1.0)
	draw_arc(Vector2.ZERO, size * (0.2 + t * 1.6), 0.0, TAU, 48, Color(1.0, 1.0, 1.0, color.a), 3.0)


func is_last_phase() -> bool:
	return phase >= data.get_phase_count() - 1


func _update_threat_attack(delta: float) -> void:
	if not is_last_phase() or not ThreatLevels.is_active(ThreatLevels.BOSS_ATTACK):
		return
	_threat_attack_left -= delta
	if _threat_attack_left <= 0.0:
		_threat_attack_left = THREAT_ATTACK_INTERVAL
		_threat_attack()


## Fires one boss bullet with the BossData bullet stats.
func fire_bullet(from: Vector2, direction: Vector2, speed_multiplier: float = 1.0) -> void:
	if _projectiles != null:
		_projectiles.fire(from, direction, data.projectile_speed * speed_multiplier,
				data.projectile_damage, data.projectile_lifetime, data.projectile_color, false, data.id)
		Sfx.play_variant_at(&"boss_shot", data.id, from)


## Fires `count` bullets all around, the first one toward `angle`.
func fire_ring(from: Vector2, count: int, angle: float = 0.0, speed_multiplier: float = 1.0) -> void:
	for i: int in count:
		fire_bullet(from, Vector2.from_angle(angle + TAU * float(i) / float(count)), speed_multiplier)


## Fires `count` bullets fanned over `spread_degrees` around `direction`.
func fire_fan(from: Vector2, direction: Vector2, count: int, spread_degrees: float, speed_multiplier: float = 1.0) -> void:
	var spread: float = deg_to_rad(spread_degrees)
	for i: int in count:
		var t: float = 0.0 if count == 1 else float(i) / float(count - 1) - 0.5
		fire_bullet(from, direction.rotated(t * spread), speed_multiplier)


func _begin_fight() -> void:
	_intro_left = 0.0
	is_fighting = true
	_on_fight_started()


func _defeat() -> void:
	is_fighting = false
	is_defeated = true
	_death_left = DEATH_TIME
	_telegraph.clear()
	_hazards.clear()
	_on_defeated()
	defeated.emit(self)
	queue_redraw()


## Clamps a global point to move_bounds shrunk by `margin`.
func clamp_to_arena(point: Vector2, margin: float) -> Vector2:
	if not move_bounds.has_area():
		return point
	var inner: Rect2 = move_bounds.grow(-margin)
	if not inner.has_area():
		return move_bounds.get_center()
	return point.clamp(inner.position, inner.end)


# --- For subclasses -----------------------------------------------------------

## Total health for the bar. Default: BossData.max_health.
func _get_max_health() -> int:
	return data.max_health


## Scales the health of the parts that share the boss's (or it could never be
## emptied) and returns the new total.
func _scale_parts(multiplier: float) -> int:
	return roundi(float(max_health) * multiplier)


## Size of the intro and death rings.
func _get_intro_radius() -> float:
	return 80.0


## Creates the parts (all of them, up front: nothing is created mid-fight).
func _build() -> void:
	pass


## Turns the parts on. Called when the intro ends.
func _on_fight_started() -> void:
	pass


## Movement and attacks, every physics frame while fighting.
func _fight(_delta: float) -> void:
	pass


## A new phase started (1, 2…).
func _on_phase_started(_new_phase: int) -> void:
	pass


## Extra attack of the last phase on threat level 5 and up. It runs on top of
## the boss's own attacks, so it must warn first (hazards and telegraph do).
## Default: a beam at the ship.
func _threat_attack() -> void:
	var direction: Vector2 = global_position.direction_to(get_target().global_position)
	get_hazards().add_beam(global_position, global_position + direction * 1400.0, 60.0, 1.1, Balance.HULL_UNIT, data.projectile_color)


## Turn every part off here.
func _on_defeated() -> void:
	pass
