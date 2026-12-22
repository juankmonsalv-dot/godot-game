class_name StillnessEffect
extends ItemEffect
## Corazón de Cronos: enemies and their bullets crawl while the ship is still.

@export_range(0.05, 1.0) var speed_factor: float = 0.45
## Seconds without moving before time slows down.
@export var delay: float = 0.12
@export var color: Color = Color(1.0, 0.31, 0.49)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	## Factor on the spawner right now (1 = none), undone exactly by _slow(1.0).
	var applied: float = 1.0
	var _still_time: float = 0.0
	var _aura: Aura


	func _setup() -> void:
		if spawner == null:
			set_physics_process(false)
			return
		_aura = Aura.new()
		_aura.color = (effect as StillnessEffect).color
		_aura.show_behind_parent = true
		_aura.hide()
		player.add_child(_aura)


	func _physics_process(delta: float) -> void:
		var data: StillnessEffect = effect as StillnessEffect
		_still_time = _still_time + delta if player.is_still() else 0.0
		var slow: bool = spawner.is_running and not player.is_dead and _still_time >= data.delay
		if slow == (applied != 1.0):
			return
		_slow(data.speed_factor if slow else 1.0)
		_aura.visible = slow
		if slow:
			play_item_sound(&"item_chronos_heart")


	func _slow(factor: float) -> void:
		if factor == applied:
			return
		spawner.enemy_speed_factor *= factor / applied
		spawner.enemy_projectile_speed_factor *= factor / applied
		applied = factor


	func _exit_tree() -> void:
		if is_instance_valid(_aura):
			_aura.queue_free()


	## Clock face around the ship while time is slow.
	class Aura:
		extends Node2D

		var color: Color
		var _time: float = 0.0

		func _process(delta: float) -> void:
			_time += delta
			queue_redraw()

		func _draw() -> void:
			draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 40, Color(color, 0.55), 2.0)
			for i: int in 12:
				var way: Vector2 = Vector2.from_angle(TAU * i / 12.0)
				draw_line(way * 38.0, way * 44.0, Color(color, 0.7), 2.0)
			draw_line(Vector2.ZERO, Vector2.from_angle(_time * 0.8) * 34.0, Color(color, 0.5), 2.0)
