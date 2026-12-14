extends FloorEvent
## Hunt (Cazar al fugitivo): a fast, valuable ship flees from the player while
## the floor's wave plays as usual. The arena grows for this floor, so the
## chase leaves the middle; an arrow on the screen edge points at the
## fugitive. Destroy it before it jumps away to earn the reward. Ends with
## the wave; if it is still running by then, it escapes.

## Arena size for this floor.
@export var arena_size: Vector2 = Vector2(4000.0, 4000.0)
## How far from the ship it appears.
@export var start_distance: float = 1100.0
## Scrap pieces it bursts into when destroyed.
@export var scrap_burst: int = 10

var _fugitive: Fugitive
var _indicator: OffscreenIndicator
var _old_arena_size: Vector2 = Vector2.ZERO
var _caught: bool = false
var _escaped: bool = false


func _on_event_start() -> void:
	if context.arena != null:
		_old_arena_size = context.arena.size
		context.arena.set_size(arena_size)
		context.arena_bounds = context.arena.get_bounds()
	_fugitive = Fugitive.new()
	add_child(_fugitive)
	_fugitive.caught.connect(_on_caught)
	_fugitive.escaped.connect(_on_escaped)
	_fugitive.start(context.player, _pick_start(), context.arena_bounds)
	if context.hud != null:
		_indicator = OffscreenIndicator.new()
		_indicator.target = _fugitive
		_indicator.color = _fugitive.color
		_indicator.label = "Fugitivo"
		context.hud.add_child(_indicator)
	_update_status()


func _on_event_process(_delta: float) -> void:
	if _fugitive != null and _fugitive.is_running:
		_update_status()


func _judge() -> bool:
	return _caught


func _on_event_stop() -> void:
	if _indicator != null:
		_indicator.queue_free()
		_indicator = null
	if context.arena != null and _old_arena_size != Vector2.ZERO:
		# Shrink back around the ship, so it is never left outside the walls.
		if context.player != null:
			context.arena.set_center(context.player.global_position)
		context.arena.set_size(_old_arena_size)


func get_fugitive() -> Fugitive:
	return _fugitive


func is_caught() -> bool:
	return _caught


## A point inside the arena, start_distance away from the ship if it fits.
func _pick_start() -> Vector2:
	var bounds: Rect2 = context.arena_bounds.grow(-200.0)
	var ship: Vector2 = context.player.global_position if context.player != null else bounds.get_center()
	var point: Vector2 = bounds.get_center()
	for attempt: int in 16:
		point = ship + Vector2.from_angle(context.rng.randf() * TAU) * start_distance
		if bounds.has_point(point):
			return point
	return point.clamp(bounds.position, bounds.end)


func _update_status() -> void:
	set_status("Escapa en %d s" % ceili(maxf(0.0, _fugitive.time_left)))


func _on_caught(fugitive: Fugitive) -> void:
	_caught = true
	if context.scrap_field != null:
		context.scrap_field.drop(fugitive.global_position, scrap_burst)
	_remove_indicator()
	set_status("¡Fugitivo destruido!")


func _on_escaped(_f: Fugitive) -> void:
	_escaped = true
	_remove_indicator()
	set_status("El fugitivo escapó")


func _remove_indicator() -> void:
	if _indicator != null:
		_indicator.queue_free()
		_indicator = null
