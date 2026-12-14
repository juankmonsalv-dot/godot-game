class_name FloorEvent
extends Node2D
## Base of every floor event scene. The EventDirector instantiates the scene,
## calls begin() when the wave starts and frees the node when the floor ends.
## Children of the event (visuals, hazards) live in world coordinates and go
## away with it, so most events need no cleanup. Anything changed outside the
## event (player stats, spawner factors, arena, camera) must be undone in
## _on_event_stop(), which always runs once (success, failure, player death).
##
## Override:
##   _on_event_start()        setup, after `data`, `context` and `reward` are set
##   _on_event_process(delta) every frame while running (paused with the tree)
##   _judge() -> bool         FloorEnd.WAVE_CLEARED: did it succeed? (default true)
##   _on_event_stop()         undo outside changes
## Call finish(success) to end the event; with FloorEnd.EVENT_FINISHED that also
## ends the floor. set_status() shows a line (timer, progress) on the HUD.

## The event is over. The floor ends right after if data.floor_end is EVENT_FINISHED.
signal finished(success: bool)
## A new status line for the HUD ("Núcleo 80 %", "0:42").
signal status_changed(text: String)

var data: EventData
var context: EventContext
## Copy of data.reward the event may change (portal multiplies it, a rescue
## adds an item). Paid only on success.
var reward: EventReward
var is_running: bool = false
## Result once finished (meaningless before).
var succeeded: bool = false
## Seconds since begin().
var elapsed: float = 0.0
## Last line sent with set_status() (the HUD shows it when the event starts).
var status_text: String = ""


## Called by the director. Do not override: use _on_event_start().
func begin(event_data: EventData, event_context: EventContext) -> void:
	data = event_data
	context = event_context
	reward = event_data.reward.duplicate() as EventReward if event_data.reward != null else EventReward.new()
	elapsed = 0.0
	is_running = true
	set_process(true)
	_on_event_start()


## Ends the event once. Safe to call more than once.
func finish(success: bool) -> void:
	if not is_running:
		return
	is_running = false
	succeeded = success
	set_process(false)
	_on_event_stop()
	finished.emit(success)


## The wave was cleared (FloorEnd.WAVE_CLEARED): judge and finish.
func notify_wave_cleared() -> void:
	finish(_judge())


## Ends the event without a result (player died, run aborted).
func abort() -> void:
	finish(false)


func set_status(text: String) -> void:
	status_text = text
	status_changed.emit(text)


func _process(delta: float) -> void:
	if not is_running:
		return
	elapsed += delta
	_on_event_process(delta)


func _on_event_start() -> void:
	pass


func _on_event_process(_delta: float) -> void:
	pass


func _judge() -> bool:
	return true


func _on_event_stop() -> void:
	pass
