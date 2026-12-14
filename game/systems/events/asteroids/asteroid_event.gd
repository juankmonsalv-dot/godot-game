extends FloorEvent
## Asteroid field (Campo de asteroides): fixed rocks all over the arena that
## stop every bullet, the ship's and the enemies'. Cover for both sides.
## Ends with the wave; the rocks go away with the event.

## Rocks per million square pixels of arena (2400 x 2400 ≈ 23 rocks).
@export var density: float = 4.0
## Empty circle kept around the ship when the rocks appear.
@export var clear_radius: float = 320.0

var _field: AsteroidField


func _on_event_start() -> void:
	_field = AsteroidField.new()
	add_child(_field)
	var bounds: Rect2 = context.arena_bounds.grow(-60.0)
	var count: int = roundi(bounds.get_area() / 1000000.0 * density)
	var ship: Vector2 = context.player.global_position if context.player != null else bounds.get_center()
	_field.generate(bounds, count, context.rng, ship, clear_radius)
	set_status("Usa las rocas como cobertura")


func get_field() -> AsteroidField:
	return _field
