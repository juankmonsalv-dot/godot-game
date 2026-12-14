extends Node
## Manual test for the camera and exploration events: plays the real run with
## one event forced on every floor and a tough ship.
## Keys: 1 chase, 2 asteroid field, 3 ion storm, 4 hunt (restarts the run).
## Open exploration_sandbox.tscn and press F6.

const RUN_SCENE: PackedScene = preload("res://levels/run/run.tscn")
const EVENTS: Array[String] = ["chase", "asteroid_field", "ion_storm", "hunt"]

## Event forced on every floor (0..3, see EVENTS).
@export_range(0, 3) var event_index: int = 3
@export var ship_hp: int = 50

var _run: Node


func _ready() -> void:
	_start()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var index: int = key.physical_keycode - KEY_1
	if index >= 0 and index < EVENTS.size():
		event_index = index
		get_viewport().set_input_as_handled()
		_start.call_deferred()


func _start() -> void:
	get_tree().paused = false
	if _run != null:
		_run.free()
	_run = RUN_SCENE.instantiate()
	var director: Node = _run.get_node("EventDirector")
	director.set(&"forced_event", load("res://data/events/%s.tres" % EVENTS[event_index]))
	add_child(_run)
	var player: Player = _run.get_node("Player")
	player.max_hp = ship_hp
	player.heal(ship_hp)
