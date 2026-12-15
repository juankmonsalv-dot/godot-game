class_name SwarmBaitNode
extends KillScrapNode
## Runtime of SwarmBaitEffect: waits `delay` into each floor, then drops the
## squad. Floors whose event spawns its own enemies (TimelineMode.NONE) skip it.

var _squad: SquadData
var _countdown: float = -1.0
var _spawning: bool = false


func _setup_tracking() -> void:
	var data: SwarmBaitEffect = effect as SwarmBaitEffect
	if data.enemy == null:
		push_error("SwarmBaitEffect: no enemy set")
		return
	_squad = data.build_squad()
	if spawner != null:
		spawner.enemy_spawned.connect(_on_enemy_spawned)


func _floor_started() -> void:
	_countdown = (effect as SwarmBaitEffect).delay if _squad != null else -1.0


func _process(delta: float) -> void:
	if _countdown < 0.0:
		return
	_countdown -= delta
	if _countdown <= 0.0:
		_countdown = -1.0
		spawn_now()


## Drops the squad now (the floor must be running). Tests call it directly.
func spawn_now() -> void:
	if spawner == null or not spawner.is_running or _squad == null \
			or spawner.timeline_mode == WaveSpawner.TimelineMode.NONE:
		return
	_spawning = true
	spawner.spawn_squad(_squad)
	_spawning = false
	show_popup("¡Enjambre!", (effect as SwarmBaitEffect).color)


func _on_enemy_spawned(enemy: Enemy) -> void:
	if _spawning:
		track(enemy, (effect as SwarmBaitEffect).scrap_per_enemy)
