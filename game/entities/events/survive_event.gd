extends FloorEvent
## "Sobrevivir": the floor's squads never stop (wave_mode LOOP). Stay alive
## for `duration` seconds; there is no need to clear the wave. Halfway the
## pressure goes up (more squads come in pairs). Ends the floor when time is up.

@export var duration: float = 60.0
## Extra squad chance added at the halfway mark (undone at the end).
@export var late_extra_squad_chance: float = 0.3

var _ramped: bool = false
var _added_chance: float = 0.0


func _on_event_start() -> void:
	_update_status()


func _on_event_process(_delta: float) -> void:
	if not _ramped and elapsed >= duration * 0.5 and context.spawner != null:
		_ramped = true
		var spawner: WaveSpawner = context.spawner
		var before: float = spawner.extra_squad_chance
		spawner.extra_squad_chance = minf(1.0, before + late_extra_squad_chance)
		_added_chance = spawner.extra_squad_chance - before
	if elapsed >= duration:
		set_status("¡Sobreviviste!")
		finish(true)
		return
	_update_status()


func _on_event_stop() -> void:
	if _added_chance > 0.0 and context.spawner != null:
		context.spawner.extra_squad_chance = maxf(0.0, context.spawner.extra_squad_chance - _added_chance)
		_added_chance = 0.0


func _update_status() -> void:
	var left: int = ceili(maxf(0.0, duration - elapsed))
	set_status("Sobrevive %d:%02d" % [left / 60, left % 60])
