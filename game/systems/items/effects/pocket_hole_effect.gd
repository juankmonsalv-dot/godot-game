class_name PocketHoleEffect
extends ItemEffect
## Agujero de bolsillo: now and then a small hole opens where enemies are
## closest together and drags them to its centre. No damage.

@export var interval: float = 10.0
@export var duration: float = 1.5
@export var radius: float = 240.0
@export var pull: float = 4200.0
## It waits until this many enemies fit in the hole.
@export var min_enemies: int = 3
@export var color: Color = Color(0.66, 0.4, 1.0)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var hole: Hole
	var time_left: float = 0.0
	var _wait: float = 0.0


	func _setup() -> void:
		if spawner == null:
			set_physics_process(false)
			return
		_wait = (effect as PocketHoleEffect).interval
		spawner.wave_cleared.connect(_close.unbind(1))


	func _physics_process(delta: float) -> void:
		if not spawner.is_running or player.is_dead:
			return
		var data: PocketHoleEffect = effect as PocketHoleEffect
		if is_instance_valid(hole):
			time_left -= delta
			if time_left <= 0.0:
				_close()
			else:
				hole.progress = 1.0 - time_left / data.duration
				_drag(data, delta)
			return
		_wait -= delta
		if _wait <= 0.0:
			_try_open(data)


	func _try_open(data: PocketHoleEffect) -> void:
		_wait = 0.5  # Looks again soon when there are too few enemies.
		var spots := PackedVector2Array()
		for enemy: Enemy in spawner.get_active_enemies():
			spots.append(enemy.global_position)
		var best: int = 0
		var center: Vector2 = Vector2.ZERO
		for spot: Vector2 in spots:
			var close: int = 0
			var sum: Vector2 = Vector2.ZERO
			for other: Vector2 in spots:
				if other.distance_squared_to(spot) <= data.radius * data.radius:
					close += 1
					sum += other
			if close > best:
				best = close
				center = sum / close
		if best < data.min_enemies:
			return
		_wait = data.interval
		time_left = data.duration
		hole = Hole.new()
		hole.color = data.color
		hole.radius = data.radius
		player.get_parent().add_child(hole)
		hole.global_position = center
		Sfx.play_at(&"item_pocket_hole", center)


	func _drag(data: PocketHoleEffect, delta: float) -> void:
		for enemy: Enemy in spawner.get_active_enemies():
			var offset: Vector2 = hole.global_position - enemy.global_position
			var distance: float = offset.length()
			if distance > 6.0 and distance <= data.radius:
				enemy.push(offset / distance * data.pull * minf(1.0, distance / 70.0) * delta)


	func _close() -> void:
		if is_instance_valid(hole):
			hole.queue_free()
		hole = null


	func _exit_tree() -> void:
		_close()


	class Hole:
		extends Node2D

		var color: Color
		var radius: float = 240.0
		var progress: float = 0.0

		func _init() -> void:
			z_index = -1

		func _process(_delta: float) -> void:
			queue_redraw()

		func _draw() -> void:
			var open: float = minf(1.0, minf(progress * 6.0, (1.0 - progress) * 6.0))
			for i: int in 4:
				var shrink: float = fposmod(i / 4.0 - progress * 3.0, 1.0)
				draw_arc(Vector2.ZERO, lerpf(24.0, radius, shrink), progress * 9.0 + i, progress * 9.0 + i + 4.6, 40,
						Color(color, 0.5 * open * (1.0 - shrink * 0.7)), 3.0)
			draw_circle(Vector2.ZERO, 30.0 * open, Color(color, 0.55))
			draw_circle(Vector2.ZERO, 24.0 * open, Color(0.02, 0.01, 0.05))
