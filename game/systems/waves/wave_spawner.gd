class_name WaveSpawner
extends Node2D
## Plays a WaveData timeline: each WaveSpawn drops a whole squad at one point
## on a ring around the target, and the spawner reports when the wave is cleared.
## Enemies and their bullets are pooled: created once and reused, never freed
## during play. Enemies whose data splits (leeches) drop their children where
## they die; the children count towards the same wave.

signal wave_started(wave: WaveData)
signal squad_spawned(squad: SquadData, position: Vector2)
signal enemy_died(enemy_data: EnemyData, position: Vector2, killed_by_player: bool)
signal wave_cleared(wave: WaveData)

const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const SPAWN_ATTEMPTS: int = 12
## Golden angle: spreads squad members evenly inside their circle.
const GOLDEN_ANGLE: float = 2.39996323

## Enemies created up front so the first wave does not stutter.
@export var prewarm_count: int = 64
## Play area in global coordinates. When set, squads appear inside it
## (still on the ring around the target). Empty = no limit.
@export var spawn_bounds: Rect2 = Rect2()
## Fixed seed for repeatable waves. 0 = random.
@export var rng_seed: int = 0

var current_wave: WaveData
var alive_count: int = 0
var is_running: bool = false

var _target: Node2D
var _pool: Array[Enemy] = []
var _elapsed: float = 0.0
## Per WaveSpawn: how many copies of its squad already appeared.
var _spawned_times: PackedInt32Array = PackedInt32Array()
var _pending_squads: int = 0
var _rng := RandomNumberGenerator.new()
var _projectiles: EnemyProjectilePool


func _ready() -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_projectiles = EnemyProjectilePool.new()
	_projectiles.name = &"EnemyProjectiles"
	add_child(_projectiles)
	for i: int in prewarm_count:
		_pool.append(_create_enemy())
	set_process(false)


func start_wave(wave: WaveData, target: Node2D) -> void:
	stop_wave()
	current_wave = wave
	_target = target
	_elapsed = 0.0
	_spawned_times.resize(wave.spawns.size())
	_spawned_times.fill(0)
	_pending_squads = wave.get_total_squads()
	alive_count = 0
	is_running = true
	set_process(true)
	wave_started.emit(wave)
	_process(0.0)


## Removes every active enemy and enemy bullet without emitting enemy_died.
func stop_wave() -> void:
	is_running = false
	set_process(false)
	for child: Node in get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			enemy.despawn()
			_pool.append(enemy)
	alive_count = 0
	_projectiles.clear()


## Enemy bullets currently in flight.
func get_projectile_count() -> int:
	return _projectiles.active_count


func _process(delta: float) -> void:
	_elapsed += delta
	var spawns: Array[WaveSpawn] = current_wave.spawns
	for i: int in spawns.size():
		var spawn: WaveSpawn = spawns[i]
		if spawn.squad == null or spawn.squad.get_size() == 0:
			continue
		if _spawned_times[i] >= spawn.times or _elapsed < spawn.start_time:
			continue
		var due: int = spawn.times
		if spawn.interval > 0.0:
			due = mini(spawn.times, int((_elapsed - spawn.start_time) / spawn.interval) + 1)
		while _spawned_times[i] < due:
			_spawn_squad(spawn.squad)
			_spawned_times[i] += 1
			_pending_squads -= 1
	if _pending_squads <= 0:
		set_process(false)
		_check_cleared()


func _spawn_squad(squad: SquadData) -> void:
	var center: Vector2 = _pick_spawn_position()
	var total: int = squad.get_size()
	var index: int = 0
	for member: SquadMember in squad.members:
		for n: int in member.count:
			# Sunflower layout: even spacing for any squad size.
			var radius: float = squad.spread * sqrt((float(index) + 0.5) / float(total))
			var offset: Vector2 = Vector2.from_angle(float(index) * GOLDEN_ANGLE) * radius
			_spawn_enemy(member.enemy, _clamp_to_bounds(center + offset))
			index += 1
	squad_spawned.emit(squad, center)


func _spawn_enemy(enemy_data: EnemyData, spawn_position: Vector2) -> void:
	var enemy: Enemy = _pool.pop_back() if not _pool.is_empty() else _create_enemy()
	enemy.move_bounds = spawn_bounds
	enemy.activate(enemy_data, _target, spawn_position, _projectiles)
	alive_count += 1


## A random point on the ring around the target, inside spawn_bounds if set.
func _pick_spawn_position() -> Vector2:
	var center: Vector2 = _target.global_position if is_instance_valid(_target) else global_position
	var point: Vector2 = center
	for attempt: int in SPAWN_ATTEMPTS:
		point = center + Vector2.from_angle(_rng.randf() * TAU) * _random_radius()
		if not spawn_bounds.has_area() or spawn_bounds.has_point(point):
			return point
	# Target is in a tight corner: spawn toward the middle of the play area.
	var inward: Vector2 = center.direction_to(spawn_bounds.get_center())
	return _clamp_to_bounds(center + inward.rotated(_rng.randf_range(-0.5, 0.5)) * _random_radius())


func _random_radius() -> float:
	return _rng.randf_range(current_wave.spawn_radius_min, current_wave.spawn_radius_max)


func _clamp_to_bounds(point: Vector2) -> Vector2:
	if not spawn_bounds.has_area():
		return point
	return point.clamp(spawn_bounds.position, spawn_bounds.end)


func _create_enemy() -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	add_child(enemy)
	enemy.died.connect(_on_enemy_died)
	return enemy


func _on_enemy_died(enemy: Enemy, killed_by_player: bool) -> void:
	var enemy_data: EnemyData = enemy.data
	var death_position: Vector2 = enemy.global_position
	# Children first, and before the parent goes back to the pool: the wave can
	# never look cleared in between, and the parent node is not reused for them.
	if killed_by_player and is_running and enemy_data.splits():
		_spawn_split(enemy_data, death_position)
	_pool.append(enemy)
	alive_count -= 1
	enemy_died.emit(enemy_data, death_position, killed_by_player)
	_check_cleared()


## Drops `split_count` children evenly around the death point.
func _spawn_split(parent: EnemyData, center: Vector2) -> void:
	var count: int = parent.split_count
	var start_angle: float = _rng.randf() * TAU
	for i: int in count:
		var offset: Vector2 = Vector2.from_angle(start_angle + TAU * float(i) / float(count)) * parent.radius
		_spawn_enemy(parent.split_into, _clamp_to_bounds(center + offset))


func _check_cleared() -> void:
	if is_running and _pending_squads <= 0 and alive_count <= 0:
		is_running = false
		_projectiles.clear()
		wave_cleared.emit(current_wave)
