extends Node
## Test scene for floor events (F6): the real run, with the chosen event on
## every floor.
## F1 meteor shower · F2 solar storm · F3 black hole: restart the floor with it
## F4 no event · F5 clear the wave (reward flow) · H full hull

const RUN_SCENE: PackedScene = preload("res://levels/run/run.tscn")
const EVENTS: Array[String] = ["meteor_shower", "solar_storm", "black_hole"]

## Event of the first floor (see EVENTS; "" = none).
@export var start_event: String = "meteor_shower"

var _run: Node
var _director: EventDirector
var _spawner: WaveSpawner
var _player: Player


func _ready() -> void:
	_run = RUN_SCENE.instantiate()
	_director = _run.get_node(^"EventDirector")
	_spawner = _run.get_node(^"WaveSpawner")
	_player = _run.get_node(^"Player")
	_director.forced_event = _load(start_event)
	add_child(_run)
	print("Events sandbox: F1 meteoros · F2 tormenta solar · F3 agujero negro · F4 sin evento · F5 limpiar oleada · H curar")


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_F1, KEY_F2, KEY_F3:
			_restart_with(EVENTS[key.keycode - KEY_F1])
		KEY_F4:
			_restart_with("")
		KEY_F5:
			if _spawner.is_running:
				_spawner.finish_wave()
		KEY_H:
			_player.heal(_player.max_hp)


func _restart_with(id: String) -> void:
	var data: EventData = _load(id)
	_director.forced_event = data
	if _spawner.is_running and _spawner.current_wave != null:
		_director.start_floor(_spawner.current_wave, data)


func _load(id: String) -> EventData:
	return load("res://data/events/%s.tres" % id) if id != "" else null
