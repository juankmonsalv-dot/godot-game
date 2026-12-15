extends Node
## Route map sandbox: the real MapScreen with maps built from the run's floors.
## Click a pulsing node (or ←/→ + Enter) to fly there; the map then offers its
## links, as in a run. R = new map, 1/2/3 = stage, F12 = screenshot to user://.

const RUN_SCENE: String = "res://levels/run/run.tscn"

var _floors: Array[WaveData] = []
var _stage_first: Array[int] = [1, 8, 15]
var _stage: int = 0
var _floor: int = 1

@onready var _map: RunMap = $RunMap
@onready var _screen: MapScreen = $MapScreen


func _ready() -> void:
	var probe: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	_floors.assign(probe.get(&"floors"))
	probe.free()
	_screen.node_chosen.connect(_on_node_chosen)
	_new_map()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_R:
			_new_map()
		KEY_1, KEY_2, KEY_3:
			_stage = key.keycode - KEY_1
			_new_map()
		KEY_F12:
			get_viewport().get_texture().get_image().save_png("user://map_sandbox.png")


func _new_map() -> void:
	_map.map = null
	_floor = _stage_first[_stage]
	_open()


func _open() -> void:
	var data: RunMapData = _map.prepare(_floors, _floor)
	if not data.has_floor(_floor):
		_floor = data.first_floor
	_screen.open(data, data.get_available(_floor))


func _on_node_chosen(node: MapNode) -> void:
	_map.visit(node)
	_floor = node.floor_number + 1
	if not _map.map.has_floor(_floor):
		_floor = _map.map.first_floor
		_map.map.path.clear()
		for each: MapNode in _map.map.get_all_nodes():
			each.visited = false
	_open()
