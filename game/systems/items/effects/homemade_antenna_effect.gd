class_name HomemadeAntennaEffect
extends ItemEffect
## Antena casera: every floor an antenna is planted in the arena. Inside its
## circle card energy comes back faster.

@export var radius: float = 210.0
## Extra energy regeneration inside: 1 = twice as fast.
@export var extra_regen: float = 1.0
@export var min_distance: float = 220.0
@export var max_distance: float = 520.0
@export var color: Color = Color(1.0, 0.17, 0.94)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var is_planted: bool = false
	var at: Vector2 = Vector2.ZERO
	var is_inside: bool = false


	func _setup() -> void:
		if spawner == null or card_hand == null:
			set_physics_process(false)
			return
		spawner.wave_started.connect(plant.unbind(1))
		spawner.wave_cleared.connect(func(_wave: WaveData) -> void: is_planted = false)
		add_sketch(_paint, -1)


	func plant() -> void:
		var data: HomemadeAntennaEffect = effect as HomemadeAntennaEffect
		var area: Rect2 = get_arena().grow(-60.0)
		is_planted = true
		is_inside = false
		for attempt: int in 12:
			var way: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(data.min_distance, data.max_distance)
			at = (player.global_position + way).clamp(area.position, area.end)
			if at.distance_to(player.global_position) >= data.min_distance and not AsteroidField.touches_any(at, 30.0):
				return


	func _physics_process(delta: float) -> void:
		if not is_planted or not is_fighting():
			return
		var data: HomemadeAntennaEffect = effect as HomemadeAntennaEffect
		var inside: bool = player.global_position.distance_to(at) <= data.radius
		if inside and not is_inside:
			Sfx.play_at(&"item_homemade_antenna", at)
		is_inside = inside
		if inside and card_hand.energy < card_hand.max_energy and card_hand.seconds_per_energy > 0.0:
			card_hand.add_energy(delta * data.extra_regen / card_hand.seconds_per_energy)


	func _paint(canvas: CanvasItem) -> void:
		if not is_planted or not is_fighting():
			return
		var data: HomemadeAntennaEffect = effect as HomemadeAntennaEffect
		var wave: float = fmod(Time.get_ticks_msec() * 0.0006, 1.0)
		canvas.draw_circle(at, data.radius, Color(data.color, 0.1 if is_inside else 0.04))
		canvas.draw_arc(at, data.radius, 0.0, TAU, 64, Color(data.color, 0.8 if is_inside else 0.35), 3.0)
		canvas.draw_arc(at, data.radius * wave, 0.0, TAU, 48, Color(data.color, 0.35 * (1.0 - wave)), 2.0)
		PropSprites.get_art("item_props", &"homemade_antenna").draw_at(canvas, at, 0.0)
