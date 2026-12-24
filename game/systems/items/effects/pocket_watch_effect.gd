class_name PocketWatchEffect
extends ItemEffect
## Reloj de bolsillo: enemy bullets fly slower while they are near the ship.

@export var radius: float = 150.0
@export_range(0.05, 1.0) var speed_factor: float = 0.75
@export var color: Color = Color(1.0, 0.94, 0.69)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		add_sketch(_paint, -1)


	func _physics_process(_delta: float) -> void:
		if is_fighting():
			var data: PocketWatchEffect = effect as PocketWatchEffect
			spawner.get_projectile_pool().drag_in_radius(player.global_position, data.radius, data.speed_factor)


	func _paint(canvas: CanvasItem) -> void:
		if not is_fighting():
			return
		var data: PocketWatchEffect = effect as PocketWatchEffect
		canvas.draw_arc(player.global_position, data.radius, 0.0, TAU, 64, Color(data.color, 0.16), 2.0)
		var hand: float = Time.get_ticks_msec() * 0.001
		for i: int in 12:
			var way: Vector2 = Vector2.from_angle(TAU * i / 12.0)
			var lit: bool = i == int(hand * 2.0) % 12
			canvas.draw_line(player.global_position + way * (data.radius - 10.0), player.global_position + way * data.radius,
					Color(data.color, 0.7 if lit else 0.25), 2.0)
