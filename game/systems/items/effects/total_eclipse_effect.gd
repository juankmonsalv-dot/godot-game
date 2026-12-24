class_name TotalEclipseEffect
extends ItemEffect
## Eclipse total: now and then enemy bullets vanish and nobody can fire, bosses
## included, for a few seconds.

@export var interval: float = 20.0
@export var duration: float = 3.0
@export var color: Color = Color(1.0, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	## Seconds left of eclipse (0 = sun is up) and until the next one.
	var time_left: float = 0.0
	var wait: float = 0.0
	var _locking: bool = false


	func _setup() -> void:
		wait = (effect as TotalEclipseEffect).interval
		add_sketch(_paint, -2)
		if spawner != null:
			spawner.wave_cleared.connect(_end.unbind(1))


	func _physics_process(delta: float) -> void:
		if not is_fighting():
			return
		var data: TotalEclipseEffect = effect as TotalEclipseEffect
		if time_left > 0.0:
			time_left -= delta
			if time_left <= 0.0:
				_end()
			return
		wait -= delta
		if wait > 0.0:
			return
		wait = data.interval
		time_left = data.duration
		spawner.get_projectile_pool().clear()
		spawner.get_projectile_pool().fire_locks += 1
		_locking = true
		NeonFx.ring(player.global_position, data.color, 260.0)
		play_item_sound(&"item_total_eclipse")


	func _end() -> void:
		time_left = 0.0
		if _locking and is_instance_valid(spawner):
			spawner.get_projectile_pool().fire_locks -= 1
		_locking = false


	func _exit_tree() -> void:
		_end()


	func _paint(canvas: CanvasItem) -> void:
		if time_left <= 0.0:
			return
		var data: TotalEclipseEffect = effect as TotalEclipseEffect
		var strength: float = minf(1.0, minf((data.duration - time_left) * 5.0, time_left * 3.0))
		canvas.draw_rect(get_arena().grow(200.0), Color(0.0, 0.0, 0.02, 0.6 * strength))
		var center: Vector2 = player.global_position
		for i: int in 24:
			var way: Vector2 = Vector2.from_angle(TAU * i / 24.0 + time_left * 0.3)
			var reach: float = 150.0 if i % 2 == 0 else 126.0
			canvas.draw_line(center + way * 104.0, center + way * reach, Color(data.color, 0.5 * strength), 4.0)
		canvas.draw_circle(center, 104.0, Color(0.02, 0.02, 0.05, 0.9 * strength))
		canvas.draw_arc(center, 104.0, 0.0, TAU, 64, Color(data.color, 0.9 * strength), 4.0)
