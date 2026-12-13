extends Node2D
## Test scene for the wave spawner. F6 to run.
## WASD move · left click damages the enemy under the cursor · Space starts the next floor.

@export var floors: Array[WaveData] = []
@export var click_damage: int = 1

var _floor_index: int = -1
var _kills: int = 0

@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _player: Area2D = $DummyPlayer
@onready var _label: Label = $Hud/Label


func _ready() -> void:
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.enemy_died.connect(_on_enemy_died)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	_player.connect(&"damaged", _on_player_damaged)
	_next_floor()


func _process(_delta: float) -> void:
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		_hit_at(get_global_mouse_position())
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_SPACE:
		if not _spawner.is_running:
			_next_floor()


func _hit_at(point: Vector2) -> void:
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 2
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_point(query, 8):
		var enemy: Enemy = hit["collider"] as Enemy
		if enemy != null:
			enemy.take_damage(click_damage)
			return


func _next_floor() -> void:
	if floors.is_empty():
		return
	_floor_index = (_floor_index + 1) % floors.size()
	_spawner.start_wave(floors[_floor_index], _player)


func _on_wave_started(wave: WaveData) -> void:
	print("Wave started: %s (%d enemies)" % [wave.display_name, wave.get_total_enemies()])


func _on_enemy_died(_enemy_data: EnemyData, _position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		_kills += 1


func _on_wave_cleared(wave: WaveData) -> void:
	print("Wave cleared: %s" % wave.display_name)


func _on_player_damaged(_health: int) -> void:
	pass


func _update_label() -> void:
	var status: String = "Oleada superada, pulsa Espacio" if not _spawner.is_running else "Enemigos vivos: %d" % _spawner.alive_count
	_label.text = "%s\n%s\nVida: %d · Bajas: %d\nWASD mover · clic dañar" % [
		_spawner.current_wave.display_name if _spawner.current_wave else "",
		status, _player.get(&"health"), _kills,
	]
