class_name CandyCloudEffect
extends ItemEffect
## Algodón de azúcar: enemies you destroy leave a sticky cloud that slows
## whoever flies through it.

@export var duration: float = 2.0
@export var radius: float = 85.0
@export_range(0.05, 1.0) var speed_factor: float = 0.6
@export var max_clouds: int = 24
@export var color: Color = Color(1.0, 0.45, 0.65)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	const TICK: float = 0.1

	var clouds := PackedVector2Array()
	var ages := PackedFloat32Array()
	## Enemies slowed right now -> their life_id.
	var slowed: Dictionary = {}
	var _tick_left: float = 0.0


	func _setup() -> void:
		if spawner == null:
			set_physics_process(false)
			return
		spawner.enemy_died.connect(_on_enemy_died)
		spawner.wave_cleared.connect(_clear.unbind(1))
		add_sketch(_paint, -1)


	func _on_enemy_died(_enemy_data: EnemyData, at: Vector2, killed_by_player: bool) -> void:
		if not killed_by_player:
			return
		if clouds.size() >= (effect as CandyCloudEffect).max_clouds:
			clouds.remove_at(0)
			ages.remove_at(0)
		clouds.append(at)
		ages.append(0.0)
		Sfx.play_at(&"item_cotton_candy", at)


	func _physics_process(delta: float) -> void:
		if clouds.is_empty() and slowed.is_empty():
			return
		var data: CandyCloudEffect = effect as CandyCloudEffect
		for i: int in ages.size():
			ages[i] += delta
		while not ages.is_empty() and ages[0] >= data.duration:
			ages.remove_at(0)
			clouds.remove_at(0)
		_tick_left -= delta
		if _tick_left <= 0.0:
			_tick_left = TICK
			_slow(data)


	func _slow(data: CandyCloudEffect) -> void:
		for enemy: Enemy in spawner.get_active_enemies():
			var inside: bool = false
			for cloud: Vector2 in clouds:
				if enemy.global_position.distance_squared_to(cloud) <= data.radius * data.radius:
					inside = true
					break
			if inside:
				slowed[enemy] = enemy.life_id
				enemy.set_speed_factor(spawner.enemy_speed_factor * data.speed_factor)
			elif slowed.get(enemy, -1) == enemy.life_id:
				enemy.set_speed_factor(spawner.enemy_speed_factor)
				slowed.erase(enemy)
		for enemy: Enemy in slowed.keys():
			if not enemy.is_active:
				slowed.erase(enemy)


	func _clear() -> void:
		clouds.clear()
		ages.clear()
		slowed.clear()


	func _exit_tree() -> void:
		if not is_instance_valid(spawner):
			return
		for enemy: Variant in slowed:
			if is_instance_valid(enemy) and enemy.is_active:
				enemy.set_speed_factor(spawner.enemy_speed_factor)


	func _paint(canvas: CanvasItem) -> void:
		var data: CandyCloudEffect = effect as CandyCloudEffect
		for i: int in clouds.size():
			var fade: float = minf(1.0, (data.duration - ages[i]) * 2.5) * minf(1.0, ages[i] * 8.0)
			for k: int in 6:
				var puff: Vector2 = Vector2.from_angle(TAU * k / 6.0 + ages[i] * 0.5 + i) * data.radius * 0.55
				canvas.draw_circle(clouds[i] + puff, data.radius * 0.42, Color(data.color, 0.09 * fade))
			canvas.draw_circle(clouds[i], data.radius * 0.6, Color(data.color.lightened(0.4), 0.1 * fade))
