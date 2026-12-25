class_name CapShieldEffect
extends ItemEffect
## Sombrero escudo: a mushroom grows in front of the ship and stops a few
## enemy bullets. Then it needs time to grow again.

@export var hits: int = 3
@export var regrow_time: float = 8.0
@export var distance: float = 50.0
@export var radius: float = 30.0
@export var color: Color = Color(0.24, 1.0, 0.63)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var hits_left: int = 0
	var _regrow_left: float = 0.0
	## 0-1, only for the drawing.
	var _grown: float = 0.0


	func _setup() -> void:
		hits_left = (effect as CapShieldEffect).hits
		add_sketch(_paint, 3)


	func get_cap_position() -> Vector2:
		return player.global_position + Vector2.from_angle(player.global_rotation) * (effect as CapShieldEffect).distance


	func _physics_process(delta: float) -> void:
		var data: CapShieldEffect = effect as CapShieldEffect
		_grown = minf(1.0, _grown + delta * 4.0) if hits_left > 0 else 0.0
		if hits_left <= 0:
			_regrow_left -= delta
			if _regrow_left <= 0.0:
				hits_left = data.hits
			return
		if not is_fighting():
			return
		var stopped: int = spawner.get_projectile_pool().clear_in_radius(get_cap_position(), data.radius)
		if stopped == 0:
			return
		hits_left -= stopped
		NeonFx.hit(get_cap_position(), data.color)
		if hits_left <= 0:
			_regrow_left = data.regrow_time
			NeonFx.explosion(get_cap_position(), data.color, 20.0)
			play_item_sound(&"item_cap_shield")


	func _paint(canvas: CanvasItem) -> void:
		if player.is_dead or hits_left <= 0:
			return
		var data: CapShieldEffect = effect as CapShieldEffect
		canvas.draw_set_transform(get_cap_position(), player.global_rotation, Vector2.ONE * _grown)
		var cap := PackedVector2Array()
		for i: int in 13:
			var angle: float = lerpf(-PI * 0.5, PI * 0.5, i / 12.0)
			cap.append(Vector2(cos(angle) * data.radius * 0.6, sin(angle) * data.radius))
		canvas.draw_rect(Rect2(-14.0, -5.0, 16.0, 10.0), Color(0.86, 0.78, 0.68))
		canvas.draw_colored_polygon(cap, Color(0.6, 0.5, 0.42))
		cap.append(cap[0])
		canvas.draw_polyline(cap, data.color, 2.5)
		# One glowing spot per bullet it can still stop.
		for i: int in hits_left:
			canvas.draw_circle(Vector2(7.0, (i - (hits_left - 1) * 0.5) * 15.0), 4.5, data.color.lightened(0.4))
		canvas.draw_set_transform(Vector2.ZERO)
