class_name WaveSpawner
extends Node2D
## Spawns the enemies of a WaveData around a target and reports when the wave is cleared.
## Enemies are pooled: they are created once and reused, never freed during play.

signal wave_started(wave: WaveData)
signal enemy_died(enemy_data: EnemyData, position: Vector2, killed_by_player: bool)
signal wave_cleared(wave: WaveData)

const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")

## Enemies created up front so the first wave does not stutter.
@export var prewarm_count: int = 64

var current_wave: WaveData
var alive_count: int = 0
var is_running: bool = false

var _target: Node2D
var _pool: Array[Enemy] = []
var _elapsed: float = 0.0
## Per group: how many enemies are already spawned.
var _spawned_per_group: PackedInt32Array = PackedInt32Array()
var _pending_spawns: int = 0


func _ready() -> void:
	for i: int in prewarm_count:
		_pool.append(_create_enemy())
	set_process(is_running)


func start_wave(wave: WaveData, target: Node2D) -> void:
	stop_wave()
	current_wave = wave
	_target = target
	_elapsed = 0.0
	_spawned_per_group.resize(wave.groups.size())
	_spawned_per_group.fill(0)
	_pending_spawns = wave.get_total_enemies()
	alive_count = 0
	is_running = true
	set_process(true)
	wave_started.emit(wave)
	_process(0.0)


## Removes every active enemy without emitting enemy_died.
func stop_wave() -> void:
	is_running = false
	set_process(false)
	for child: Node in get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			enemy.despawn()
			_pool.append(enemy)
	alive_count = 0


func _process(delta: float) -> void:
	_elapsed += delta
	var groups: Array[WaveGroup] = current_wave.groups
	for i: int in groups.size():
		var group: WaveGroup = groups[i]
		if _spawned_per_group[i] >= group.count or _elapsed < group.start_delay:
			continue
		var due: int = group.count
		if group.spawn_interval > 0.0:
			due = mini(group.count, int((_elapsed - group.start_delay) / group.spawn_interval) + 1)
		while _spawned_per_group[i] < due:
			_spawn(group.enemy)
			_spawned_per_group[i] += 1
			_pending_spawns -= 1
	if _pending_spawns <= 0:
		set_process(false)
		_check_cleared()


func _spawn(enemy_data: EnemyData) -> void:
	var enemy: Enemy = _pool.pop_back() if not _pool.is_empty() else _create_enemy()
	var center: Vector2 = _target.global_position if is_instance_valid(_target) else global_position
	var distance: float = randf_range(current_wave.spawn_radius_min, current_wave.spawn_radius_max)
	var spawn_position: Vector2 = center + Vector2.from_angle(randf() * TAU) * distance
	enemy.activate(enemy_data, _target, spawn_position)
	alive_count += 1


func _create_enemy() -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	add_child(enemy)
	enemy.died.connect(_on_enemy_died)
	return enemy


func _on_enemy_died(enemy: Enemy, killed_by_player: bool) -> void:
	_pool.append(enemy)
	alive_count -= 1
	enemy_died.emit(enemy.data, enemy.global_position, killed_by_player)
	_check_cleared()


func _check_cleared() -> void:
	if is_running and _pending_spawns <= 0 and alive_count <= 0:
		is_running = false
		wave_cleared.emit(current_wave)
