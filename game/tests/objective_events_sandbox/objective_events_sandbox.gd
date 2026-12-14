extends Node
## Test scene for the objective and encounter events (F6): the real run, with
## the chosen event on every floor.
## 1 defend the core · 2 crystal harvest · 3 survive · 4 merchant
## 5 ship in distress · 6 unstable portal: restart the floor with it
## 0 no event · F5 clear the wave (reward flow) · H full hull · M +100 money

const RUN_SCENE: PackedScene = preload("res://levels/run/run.tscn")
const EVENTS: Array[String] = ["defend_core", "crystal_harvest", "survive", "merchant", "distress", "unstable_portal"]

## Event of the first floor (see EVENTS; "" = none).
@export var start_event: String = "defend_core"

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
	print("Objective events sandbox: 1 núcleo · 2 recolección · 3 sobrevivir · 4 mercader · 5 nave en apuros · 6 portal · 0 sin evento · F5 limpiar oleada · H curar · M +100 dinero")


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			_restart_with(EVENTS[key.keycode - KEY_1])
		KEY_0:
			_restart_with("")
		KEY_F5:
			if _spawner.is_running:
				_spawner.finish_wave()
		KEY_H:
			_player.heal(_player.max_hp)
		KEY_M:
			GameState.add_loot(100, 0)


func _restart_with(id: String) -> void:
	var data: EventData = _load(id)
	_director.forced_event = data
	if _spawner.current_wave != null:
		_director.start_floor(_spawner.current_wave, data)


func _load(id: String) -> EventData:
	return load("res://data/events/%s.tres" % id) if id != "" else null
