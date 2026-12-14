extends FloorEvent
## Chase (Persecución): the screen scrolls in one direction for the whole
## floor and squads come from the front. See ChaseScroll. Ends with the wave;
## the arena comes back around the ship.

const DIRECTIONS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]

@export var scroll_speed: float = 150.0

var _scroll: ChaseScroll


func _on_event_start() -> void:
	var camera: RunCamera = context.camera as RunCamera
	if camera == null or context.arena == null:
		push_warning("Chase event needs the RunCamera and the Arena")
		finish(true)
		return
	_scroll = ChaseScroll.new()
	_scroll.scroll_speed = scroll_speed
	add_child(_scroll)
	var direction: Vector2 = DIRECTIONS[context.rng.randi() % DIRECTIONS.size()]
	_scroll.start(context.player, camera, context.arena, context.spawner, direction)
	set_status("¡Mantén el ritmo de la pantalla!")


func _on_event_stop() -> void:
	if _scroll != null:
		_scroll.stop()
