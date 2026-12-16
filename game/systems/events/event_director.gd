class_name EventDirector
extends Node2D
## Decides which event (if any) a floor gets and runs it next to the wave.
## The run calls, per floor:
##   choose_event(wave, floor_number) -> EventData   before the banner
##   start_floor(wave, event)                         instead of WaveSpawner.start_wave
##   end_floor() -> EventReward                       on WaveSpawner.wave_cleared
##   stop()                                           when the ship dies
## With FloorEnd.EVENT_FINISHED the spawner holds its wave_cleared until the
## event calls finish(); then the director ends the wave (WaveSpawner.finish_wave),
## and the run sees the usual wave_cleared. Event nodes are children of the
## director (world coordinates) and are freed at the end of the floor.

signal event_started(event: FloorEvent)
signal event_status_changed(text: String)
signal event_finished(event_data: EventData, success: bool)

@export var event_pool: EventPool
## Chance that a floor without a fixed event gets a random one.
@export_range(0.0, 1.0) var event_chance: float = 0.35
## Every floor gets this event, ignoring chance and floor limits (testing).
@export var forced_event: EventData

## Filled once by the run; wave, floor_number and rng are set every floor.
var context := EventContext.new()
var current_event: FloorEvent
var current_data: EventData

var _rng := RandomNumberGenerator.new()
var _last_event_id: StringName = &""
var _result: EventReward
## True while stop() aborts the event: no reward and no end of the wave.
var _stopping: bool = false


func _ready() -> void:
	_rng.randomize()
	context.rng = _rng


## The event of this floor: the floor's own (WaveData.event), the forced one,
## or a random one from the pool. Null = plain floor.
func choose_event(wave: WaveData, floor_number: int) -> EventData:
	if forced_event != null:
		return forced_event
	if wave != null and wave.event != null:
		return wave.event
	if event_pool == null or (wave != null and not wave.allow_random_event):
		return null
	if _rng.randf() >= event_chance:
		return null
	return event_pool.pick(floor_number, wave, _rng, _last_event_id)


## Starts the wave in the event's mode, then the event. `event` may be null.
func start_floor(wave: WaveData, event: EventData) -> void:
	stop()
	_result = null
	context.wave = wave
	context.floor_number = _get_floor_number()
	var spawner: WaveSpawner = context.spawner
	var mode: WaveSpawner.TimelineMode = WaveSpawner.TimelineMode.ONCE
	if event != null:
		match event.wave_mode:
			EventData.WaveMode.LOOP:
				mode = WaveSpawner.TimelineMode.LOOP
			EventData.WaveMode.NONE:
				mode = WaveSpawner.TimelineMode.NONE
	spawner.event_affix = event.companion_affix if event != null else null
	spawner.event_affix_chance = event.companion_chance if event != null else 0.0
	spawner.hold_clear = event != null and event.floor_end == EventData.FloorEnd.EVENT_FINISHED
	spawner.start_wave(wave, context.player, mode)
	if event == null:
		return
	var node: FloorEvent = event.scene.instantiate() as FloorEvent if event.scene != null else null
	if node == null:
		push_error("EventDirector: scene of event '%s' is not a FloorEvent" % event.id)
		spawner.hold_clear = false
		return
	current_data = event
	current_event = node
	_last_event_id = event.id
	node.name = String(event.id).to_pascal_case() if event.id != &"" else "FloorEvent"
	node.finished.connect(_on_event_finished.bind(node))
	node.status_changed.connect(event_status_changed.emit)
	add_child(node)
	node.begin(event, context)
	event_started.emit(node)


## The wave is over: judges a running event and returns what it earned
## (null when there was no event or it failed). Frees the event.
func end_floor() -> EventReward:
	if current_event != null and current_event.is_running:
		current_event.notify_wave_cleared()
	var result: EventReward = _result
	_release_event()
	context.spawner.hold_clear = false
	context.spawner.event_affix = null
	_result = null
	return result


## Aborts the event (ship destroyed, run reset). The wave is the run's business.
func stop() -> void:
	if current_event != null and current_event.is_running:
		_stopping = true
		current_event.abort()
		_stopping = false
	_release_event()
	if context.spawner != null:
		context.spawner.hold_clear = false
		context.spawner.event_affix = null
	GravityField.clear()


func _on_event_finished(success: bool, node: FloorEvent) -> void:
	if node != current_event:
		return
	_result = node.reward if success else null
	event_finished.emit(current_data, success)
	if _stopping:
		return
	if current_data.floor_end == EventData.FloorEnd.EVENT_FINISHED:
		var spawner: WaveSpawner = context.spawner
		spawner.hold_clear = false
		# Deferred: the event may finish inside a physics callback.
		spawner.finish_wave.call_deferred()


func _release_event() -> void:
	if current_event != null:
		current_event.queue_free()
	current_event = null
	current_data = null


func _get_floor_number() -> int:
	var state: Node = get_node_or_null(^"/root/GameState")
	return int(state.get(&"floor_number")) if state != null else context.floor_number
