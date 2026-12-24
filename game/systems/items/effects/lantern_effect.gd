class_name LanternEffect
extends ItemEffect
## Farol: your hits do a bit more damage to enemies near the ship. It also
## lights a wider circle in dark places (DarkEdgesEffect asks for LIGHT).

const LIGHT: StringName = &"lantern_light"

@export var radius: float = 200.0
@export var damage_bonus: float = 0.1
@export var color: Color = Color(1.0, 0.93, 0.75)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		player.set_meta(LIGHT, true)
		player.hit_dealt.connect(_on_hit_dealt)
		add_sketch(_paint, -1)


	func _on_hit_dealt(target: Node2D, _at: Vector2, amount: float, _critical: bool) -> void:
		var data: LanternEffect = effect as LanternEffect
		if target != null and target.global_position.distance_to(player.global_position) <= data.radius:
			target.call(&"take_damage", amount * data.damage_bonus)


	func _paint(canvas: CanvasItem) -> void:
		if player.is_dead:
			return
		var data: LanternEffect = effect as LanternEffect
		var waver: float = 1.0 + 0.02 * sin(Time.get_ticks_msec() * 0.009)
		for i: int in 4:
			canvas.draw_circle(player.global_position, data.radius * (1.0 - i * 0.22) * waver, Color(data.color, 0.025))
		canvas.draw_arc(player.global_position, data.radius, 0.0, TAU, 64, Color(data.color, 0.22), 2.0)
