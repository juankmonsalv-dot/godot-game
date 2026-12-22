class_name GuillotineEffect
extends ItemEffect
## Guillotina láser: enemies left almost without health die at once (not bosses).

@export_range(0.0, 1.0) var threshold: float = 0.15
@export var color: Color = Color(1.0, 0.29, 0.42)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		if spawner == null:
			return
		spawner.enemy_spawned.connect(_watch)
		for enemy: Enemy in spawner.get_active_enemies():
			_watch(enemy)


	func _watch(enemy: Enemy) -> void:
		# Enemies are pooled: each node is connected only once.
		var on_damaged: Callable = _on_damaged.bind(enemy)
		if not enemy.damaged.is_connected(on_damaged):
			enemy.damaged.connect(on_damaged)


	func _on_damaged(_amount: int, enemy: Enemy) -> void:
		# `damaged` comes before the health goes down, so look after the hit.
		_check.call_deferred(enemy)


	func _check(enemy: Enemy) -> void:
		if not is_instance_valid(enemy) or not enemy.is_active or enemy.health <= 0:
			return
		var data: GuillotineEffect = effect as GuillotineEffect
		if float(enemy.health) >= float(enemy.max_health) * data.threshold:
			return
		var at: Vector2 = enemy.global_position
		enemy.take_damage(enemy.health + enemy.shield)
		if enemy.is_active or player == null or player.get_parent() == null:
			return
		var slash := Slash.new()
		slash.color = data.color
		player.get_parent().add_child(slash)
		slash.global_position = at
		Sfx.play_at(&"item_laser_guillotine", at)


	## Falling blade of light that frees itself.
	class Slash:
		extends Node2D

		const TIME: float = 0.18
		var color: Color
		var _age: float = 0.0

		func _process(delta: float) -> void:
			_age += delta
			if _age >= TIME:
				queue_free()
			queue_redraw()

		func _draw() -> void:
			var t: float = _age / TIME
			var y: float = lerpf(-30.0, 14.0, minf(1.0, t * 2.0))
			draw_line(Vector2(-26.0, y + 8.0), Vector2(26.0, y - 8.0), Color(color, 1.0 - t), 5.0)
			draw_line(Vector2(-24.0, y + 8.0), Vector2(24.0, y - 8.0), Color(1.0, 1.0, 1.0, 1.0 - t), 2.0)
