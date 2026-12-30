class_name FruitingBodyEffect
extends ItemEffect
## Cuerpo fructífero: enemies you destroy leave mushrooms of yours. Two close
## ones are joined by a thread that burns enemies.

@export var max_mushrooms: int = 8
@export var link_range: float = 300.0
## Two mushrooms never grow closer than this: they would make no thread.
@export var min_gap: float = 70.0
@export var damage_per_tick: int = 30
@export var tick: float = 0.3334
@export var thread_width: float = 14.0
@export var color: Color = Color(0.24, 1.0, 0.63)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var mushrooms := PackedVector2Array()
	## Pairs of indices of `mushrooms`.
	var threads: Array[Vector2i] = []
	var _tick_left: float = 0.0


	func _setup() -> void:
		if spawner == null:
			set_physics_process(false)
			return
		spawner.enemy_died.connect(_on_enemy_died)
		spawner.wave_cleared.connect(_clear.unbind(1))
		add_sketch(_paint, -1)


	func _on_enemy_died(_enemy_data: EnemyData, at: Vector2, killed_by_player: bool) -> void:
		var data: FruitingBodyEffect = effect as FruitingBodyEffect
		if not killed_by_player:
			return
		for other: Vector2 in mushrooms:
			if other.distance_to(at) < data.min_gap:
				return
		if mushrooms.size() >= data.max_mushrooms:
			mushrooms.remove_at(0)
		mushrooms.append(at)
		threads.clear()
		for a: int in mushrooms.size():
			for b: int in range(a + 1, mushrooms.size()):
				if mushrooms[a].distance_to(mushrooms[b]) <= data.link_range:
					threads.append(Vector2i(a, b))
		Sfx.play_at(&"item_fruiting_body", at)


	func _clear() -> void:
		mushrooms.clear()
		threads.clear()


	func _physics_process(delta: float) -> void:
		_tick_left -= delta
		if _tick_left > 0.0 or threads.is_empty() or not is_fighting():
			return
		var data: FruitingBodyEffect = effect as FruitingBodyEffect
		_tick_left = data.tick
		# Every enemy burns once per tick, however many threads it touches.
		for enemy: Enemy in spawner.get_active_enemies():
			if _touches(enemy.global_position, enemy.data.radius + data.thread_width):
				enemy.take_damage(data.damage_per_tick)
		var boss: Boss = spawner.current_boss
		if is_instance_valid(boss) and boss.is_fighting and _touches(boss.global_position, Shockwave.BOSS_REACH):
			boss.apply_damage(data.damage_per_tick)


	func _touches(at: Vector2, reach: float) -> bool:
		for pair: Vector2i in threads:
			var close: Vector2 = Geometry2D.get_closest_point_to_segment(at, mushrooms[pair.x], mushrooms[pair.y])
			if close.distance_squared_to(at) <= reach * reach:
				return true
		return false


	func _paint(canvas: CanvasItem) -> void:
		var data: FruitingBodyEffect = effect as FruitingBodyEffect
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		for pair: Vector2i in threads:
			var from: Vector2 = mushrooms[pair.x]
			var to: Vector2 = mushrooms[pair.y]
			canvas.draw_line(from, to, Color(data.color, 0.14 + 0.08 * pulse), data.thread_width * 2.0)
			canvas.draw_line(from, to, Color(data.color.lightened(0.3), 0.85), 3.0)
		var art: PixelShipArt = PropSprites.get_art("item_props", &"fruiting_body")
		for at: Vector2 in mushrooms:
			art.draw_at(canvas, at, 0.0)
