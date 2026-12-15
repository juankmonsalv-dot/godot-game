class_name PirateSignalNode
extends ItemEffectNode
## Runtime of PirateSignalEffect. Rolls each floor; the pirate is a pooled
## enemy, caught through enemy_spawned while it is being spawned. When its
## time runs out it is destroyed (not a kill: no scrap) and steals money.

var pirate: Enemy

var _arrive_in: float = -1.0
var _escape_in: float = -1.0
var _spawning: bool = false
var _rng := RandomNumberGenerator.new()


func _setup() -> void:
	_rng.randomize()
	if spawner == null:
		return
	spawner.wave_started.connect(_on_wave_started)
	spawner.enemy_spawned.connect(_on_enemy_spawned)


func _on_wave_started(_wave: WaveData) -> void:
	_release()
	var data: PirateSignalEffect = effect as PirateSignalEffect
	_arrive_in = -1.0
	if data.enemy != null and _rng.randf() < data.chance:
		_arrive_in = _rng.randf_range(data.arrive_min, maxf(data.arrive_min, data.arrive_max))


func _process(delta: float) -> void:
	if _arrive_in >= 0.0:
		_arrive_in -= delta
		if _arrive_in <= 0.0:
			_arrive_in = -1.0
			spawn_now()
	if is_instance_valid(pirate) and _escape_in >= 0.0:
		_escape_in -= delta
		if _escape_in <= 0.0:
			_escape()


## Brings the pirate in now (the floor must be running). Tests call it directly.
func spawn_now() -> void:
	if spawner == null or not spawner.is_running or player == null \
			or spawner.timeline_mode == WaveSpawner.TimelineMode.NONE:
		return
	var data: PirateSignalEffect = effect as PirateSignalEffect
	var at: Vector2 = player.global_position + Vector2.from_angle(_rng.randf() * TAU) * data.spawn_distance
	_spawning = true
	spawner.spawn_enemy_at(data.enemy, at)
	_spawning = false
	if pirate != null:
		show_popup("¡Señal pirata!", data.color)


## Seconds left before the pirate escapes (-1 = no pirate).
func get_escape_time_left() -> float:
	return _escape_in if is_instance_valid(pirate) else -1.0


func _on_enemy_spawned(enemy: Enemy) -> void:
	if not _spawning:
		return
	pirate = enemy
	_escape_in = (effect as PirateSignalEffect).escape_time
	enemy.died.connect(_on_pirate_died, CONNECT_ONE_SHOT)


func _on_pirate_died(enemy: Enemy, killed_by_player: bool) -> void:
	if enemy != pirate:
		return
	pirate = null
	_escape_in = -1.0
	if not killed_by_player:
		return
	var data: PirateSignalEffect = effect as PirateSignalEffect
	if inventory.scrap_field != null and data.scrap_pieces > 0:
		inventory.scrap_field.drop(enemy.global_position, data.scrap_pieces)
	show_popup("¡Pirata abatido!", data.color)


func _escape() -> void:
	var data: PirateSignalEffect = effect as PirateSignalEffect
	var target: Enemy = pirate
	pirate = null
	_escape_in = -1.0
	if target.died.is_connected(_on_pirate_died):
		target.died.disconnect(_on_pirate_died)
	if target.is_active:
		target.destroy()
	# By path, not the GameState identifier: see ScrapField._collect().
	var game_state: Node = get_node_or_null(^"/root/GameState")
	if game_state == null:
		return
	var money: int = int(game_state.get(&"money"))
	var stolen: int = mini(money, maxi(data.steal_min, floori(float(money) * data.steal_fraction)))
	if stolen > 0:
		game_state.call(&"add_loot", -stolen, 0)
	show_popup("Los piratas escapan: -%d $" % stolen, data.color)


## The floor ended with the pirate still around (boss, skipped floor): forget it.
func _release() -> void:
	if is_instance_valid(pirate) and pirate.died.is_connected(_on_pirate_died):
		pirate.died.disconnect(_on_pirate_died)
	pirate = null
	_escape_in = -1.0
