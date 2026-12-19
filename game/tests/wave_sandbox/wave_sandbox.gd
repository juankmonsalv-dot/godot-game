extends Node2D
## Test scene for waves (F6): the real ship against every floor, no cards.
## WASD move · mouse aim · left click shoot · Space starts the next floor
## once cleared · N / B jump to the next / previous floor at any time.

@export var floors: Array[WaveData] = []

var _floor_index: int = -1
var _kills: int = 0

@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _player: Player = $Player
@onready var _label: Label = $Hud/Label


func _ready() -> void:
	_spawner.enemy_died.connect(_on_enemy_died)
	_next_floor()


func _process(_delta: float) -> void:
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_SPACE:
			if not _spawner.is_running:
				_next_floor()
		KEY_N:
			_next_floor()
		KEY_B:
			_next_floor(-1)


func _next_floor(step: int = 1) -> void:
	if floors.is_empty():
		return
	_floor_index = posmod(_floor_index + step, floors.size())
	_player.heal(_player.max_hp)
	_spawner.start_wave(floors[_floor_index], _player)


func _on_enemy_died(_enemy_data: EnemyData, _position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		_kills += 1


func _update_label() -> void:
	var status: String = "Enemigos vivos: %d" % _spawner.alive_count if _spawner.is_running else "Oleada superada, pulsa Espacio"
	var wave: WaveData = _spawner.current_wave
	_label.text = "%s\n%s\nCasco: %d/%d · Bajas: %d · N/B: cambiar piso" % [
		"Etapa %d · %s" % [wave.stage, wave.display_name] if wave else "",
		status, _player.hp, _player.max_hp, _kills,
	]
