class_name MidnightBellEffect
extends ItemEffect
## Las doce en punto: the clock of MidnightBehavior. Every `interval` seconds
## the bell rings and every waiting bullet flies to the cursor, harder.

@export var interval: float = 3.0
@export var damage_multiplier: float = 1.6
@export var color: Color = Color(1.0, 0.94, 0.69)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var time_left: float = 0.0


	func _setup() -> void:
		time_left = (effect as MidnightBellEffect).interval
		add_sketch(_paint, 1)


	func _physics_process(delta: float) -> void:
		var data: MidnightBellEffect = effect as MidnightBellEffect
		if player.is_dead:
			return
		time_left -= delta
		if time_left > 0.0:
			return
		time_left += data.interval
		if MidnightBehavior.release_all(get_aim_point(), data.damage_multiplier) > 0:
			play_item_sound(&"item_midnight_bell")
			NeonFx.ring(player.global_position, data.color, 90.0)


	func get_aim_point() -> Vector2:
		if player.aim_direction != Vector2.ZERO:
			return player.global_position + player.aim_direction.normalized() * 600.0
		return player.get_global_mouse_position()


	func _paint(canvas: CanvasItem) -> void:
		if player.is_dead or MidnightBehavior.held.is_empty():
			return
		var data: MidnightBellEffect = effect as MidnightBellEffect
		var share: float = 1.0 - time_left / data.interval
		canvas.draw_arc(player.global_position, 46.0, -PI * 0.5, -PI * 0.5 + TAU * share, 48, Color(data.color, 0.35 + 0.55 * share), 3.0)
		canvas.draw_line(player.global_position + Vector2(0.0, -40.0), player.global_position + Vector2(0.0, -52.0), data.color, 3.0)
