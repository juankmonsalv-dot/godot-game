extends Node
## Test scene for the decision events: the real run with the ship invulnerable
## and 300 money. Keys 1-9 and 0 open each event (the list is on screen); then
## 1-4 or the mouse pick a choice. Each event shows its animated illustration;
## G opens an event without one (generic placeholder). M adds 100 money (F-keys belong to the
## debug panel). The active effects show on the right and apply to the next
## floors as in a normal run.

const RUN_SCENE: PackedScene = preload("res://levels/run/run.tscn")
const POOL_PATH: String = "res://data/decisions/decision_pool.tres"
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]

var _run: Node
var _director: DecisionDirector
var _help := Label.new()
var _pool: DecisionPool


func _ready() -> void:
	_pool = load(POOL_PATH) as DecisionPool
	_run = RUN_SCENE.instantiate()
	add_child(_run)
	_director = _run.get_node(^"DecisionDirector")
	_director.chance = 0.0
	var player: Player = _run.get_node(^"Player")
	player.invulnerability_time = 9999.0
	player.take_damage(0)
	GameState.add_loot(300, 0)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_help.position = Vector2(16.0, 140.0)
	_help.add_theme_font_size_override(&"font_size", 14)
	_help.modulate = Color(1.0, 1.0, 1.0, 0.75)
	var lines: PackedStringArray = PackedStringArray(["Sandbox de eventos de decisión"])
	for i: int in _pool.events.size():
		lines.append("%d  %s" % [(i + 1) % 10, _pool.events[i].title])
	lines.append("G  evento sin ilustración (genérico)")
	lines.append("M  +100 de dinero")
	_help.text = "\n".join(lines)
	layer.add_child(_help)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	var key: Key = (event as InputEventKey).keycode
	if key == KEY_M:
		GameState.add_loot(100, 0)
		return
	if (_run.get_node(^"DecisionScreen") as DecisionScreen).is_open:
		return
	var index: int = KEYS.find(key)
	var decision: DecisionEventData
	if key == KEY_G:
		decision = _make_plain_event()
	elif index >= 0 and index < _pool.events.size():
		decision = _pool.events[index]
	if decision == null:
		return
	get_viewport().set_input_as_handled()
	_director.forced_event = decision
	await _director.run_before_floor(maxi(2, GameState.floor_number))
	_director.forced_event = null


## An event with no illustration, to see the generic placeholder.
func _make_plain_event() -> DecisionEventData:
	var event := DecisionEventData.new()
	event.id = &"sandbox_plain"
	event.title = "Señal desconocida"
	event.text = "Un evento futuro sin ilustración propia muestra este fondo genérico."
	var choice := DecisionChoice.new()
	choice.label = "Seguir"
	var outcome := DecisionOutcome.new()
	outcome.text = "Nada pasa."
	choice.outcomes = [outcome]
	event.choices = [choice]
	return event
