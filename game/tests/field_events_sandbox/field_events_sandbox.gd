extends Node
## Test scene for the events of issue #209 (F6): the real run, with the chosen
## event on every floor.
## 1 cargo train · 2 sealed vault · 3 abandoned turrets · 4 orbital strike
## 5 nests · 6 ring race · 7 frigate assault: restart the floor with it
## 0 no event · F5 clear the wave (reward flow) · H full hull

const RUN_SCENE: PackedScene = preload("res://levels/run/run.tscn")
const EVENTS: Array[String] = ["cargo_train", "sealed_vault", "abandoned_turrets", "orbital_strike", "nests",
		"ring_race", "frigate_assault"]

## Event of the first floor (see EVENTS; "" = none).
@export var start_event: String = "cargo_train"

var _director: EventDirector
var _spawner: WaveSpawner
var _player: Player


func _ready() -> void:
	var run: Node = RUN_SCENE.instantiate()
	_director = run.get_node(^"EventDirector")
	_spawner = run.get_node(^"WaveSpawner")
	_player = run.get_node(^"Player")
	_director.forced_event = _load(start_event)
	add_child(run)
	print("Eventos nuevos: 1 tren · 2 bóveda · 3 torretas · 4 bombardeo · 5 nidos · 6 aros · 7 fragata · 0 sin evento · F5 limpiar oleada · H curar")


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
			_restart_with(EVENTS[key.keycode - KEY_1])
		KEY_0:
			_restart_with("")
		KEY_F5:
			if _spawner.is_running:
				_spawner.finish_wave()
		KEY_H:
			_player.heal(_player.max_hp)


func _restart_with(id: String) -> void:
	var data: EventData = _load(id)
	_director.forced_event = data
	if _spawner.current_wave != null:
		_director.start_floor(_spawner.current_wave, data)


func _load(id: String) -> EventData:
	return load("res://data/events/%s.tres" % id) if id != "" else null
