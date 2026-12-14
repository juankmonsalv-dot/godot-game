extends FloorEvent
## "Defender el núcleo": a station appears in the middle of the arena and the
## floor's enemies go for it instead of the ship. Keep it alive until the wave
## is cleared to earn the bonus. If it falls the ship does not die: the event
## fails (no bonus), and the enemies turn on the ship for the rest of the floor.

const CORE_SCRIPT: GDScript = preload("res://entities/events/core/defense_core.gd")
const INDICATOR_SCRIPT: GDScript = preload("res://ui/hud/offscreen_indicator.gd")

## Core health on floor 1; it grows a little every floor.
@export var base_health: int = 30
@export var health_per_floor: int = 2

var core: DefenseCore
var _indicator: OffscreenIndicator


func _on_event_start() -> void:
	core = CORE_SCRIPT.new() as DefenseCore
	core.max_health = base_health + health_per_floor * context.floor_number
	core.name = &"Core"
	add_child(core)
	core.global_position = context.arena_bounds.get_center() if context.arena_bounds.has_area() else Vector2.ZERO
	core.health_changed.connect(_on_core_health_changed)
	core.destroyed.connect(_on_core_destroyed)
	if context.spawner != null:
		context.spawner.set_target(core)
	if context.hud != null:
		_indicator = INDICATOR_SCRIPT.new() as OffscreenIndicator
		_indicator.target = core
		_indicator.color = DefenseCore.COLOR
		_indicator.label = "Núcleo"
		context.hud.add_child(_indicator)
	_on_core_health_changed(core.health, core.max_health)


func _judge() -> bool:
	return core != null and not core.is_destroyed


func _on_event_stop() -> void:
	# Enemies still alive (core lost, ship died) go back to the ship.
	if context.spawner != null and context.player != null:
		context.spawner.set_target(context.player)
	if is_instance_valid(_indicator):
		_indicator.queue_free()


func _on_core_health_changed(health: int, max_health: int) -> void:
	set_status("Núcleo: %d %%" % roundi(100.0 * float(health) / float(maxi(1, max_health))))


func _on_core_destroyed() -> void:
	set_status("Núcleo destruido")
	finish(false)
