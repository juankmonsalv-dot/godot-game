class_name PlasmaWakeEffect
extends ItemEffect
## Estela de plasma: after using the ability the ship leaves a burning wake.

@export var duration: float = 3.0
## Seconds each piece of the wake keeps burning.
@export var burn_time: float = 2.0
@export var damage_per_tick: int = 3
@export var tick: float = 0.5
@export var radius: float = 26.0
@export var color: Color = Color(1.0, 0.42, 0.16)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	const STEP: float = 18.0

	var time_left: float = 0.0
	var _tick_left: float = 0.0
	var _trail: Trail


	func _setup() -> void:
		set_physics_process(false)
		var ability: ShipAbilityController = get_ability()
		if ability != null:
			ability.ability_used.connect(func(_used: ShipAbility) -> void: ignite())
		if spawner != null:
			spawner.wave_cleared.connect(_stop.unbind(1))


	func ignite() -> void:
		var data: PlasmaWakeEffect = effect as PlasmaWakeEffect
		if _trail == null:
			_trail = Trail.new()
			_trail.color = data.color
			_trail.radius = data.radius
			_trail.burn_time = data.burn_time
			player.get_parent().add_child(_trail)
		time_left = data.duration
		set_physics_process(true)
		play_item_sound(&"item_plasma_wake")


	func _physics_process(delta: float) -> void:
		var data: PlasmaWakeEffect = effect as PlasmaWakeEffect
		_trail.advance(delta)
		if time_left > 0.0 and not player.is_dead:
			time_left -= delta
			_trail.extend(player.global_position, STEP)
		elif _trail.points.is_empty():
			set_physics_process(false)
			return
		_tick_left -= delta
		if _tick_left <= 0.0:
			_tick_left = data.tick
			_burn(data)


	func _burn(data: PlasmaWakeEffect) -> void:
		if spawner == null or not spawner.is_running:
			return
		for enemy: Enemy in spawner.get_active_enemies():
			if _trail.touches(enemy.global_position, data.radius + enemy.data.radius):
				enemy.take_damage(data.damage_per_tick)
		var boss: Boss = spawner.current_boss
		if is_instance_valid(boss) and boss.is_fighting \
				and _trail.touches(boss.global_position, data.radius + Shockwave.BOSS_REACH):
			boss.apply_damage(data.damage_per_tick)


	func _stop() -> void:
		time_left = 0.0


	func _exit_tree() -> void:
		if is_instance_valid(_trail):
			_trail.queue_free()


	class Trail:
		extends Node2D

		var points := PackedVector2Array()
		var ages := PackedFloat32Array()
		var color: Color
		var radius: float = 26.0
		var burn_time: float = 2.0

		func _init() -> void:
			z_index = -1

		func extend(at: Vector2, step: float) -> void:
			if points.is_empty() or points[points.size() - 1].distance_to(at) >= step:
				points.append(at)
				ages.append(0.0)

		func advance(delta: float) -> void:
			for i: int in ages.size():
				ages[i] += delta
			while not ages.is_empty() and ages[0] >= burn_time:
				ages.remove_at(0)
				points.remove_at(0)
			queue_redraw()

		func touches(at: Vector2, reach: float) -> bool:
			for point: Vector2 in points:
				if point.distance_squared_to(at) <= reach * reach:
					return true
			return false

		func _draw() -> void:
			if points.size() < 2:
				return
			var local := PackedVector2Array()
			for i: int in points.size():
				# The flame shakes a little and settles as it dies.
				var shake: float = sin(ages[i] * 21.0 + i * 2.1) * 3.0
				local.append(to_local(points[i]) + Vector2(shake, -shake))
			_ribbon(local, color, 1.9, 0.18)
			_ribbon(local, color, 1.15, 0.45)
			_ribbon(local, color.lightened(0.35), 0.6, 0.8)
			_ribbon(local, color.lightened(0.8), 0.22, 1.0)

		func _ribbon(local: PackedVector2Array, tone: Color, width: float, alpha: float) -> void:
			var colors := PackedColorArray()
			for age: float in ages:
				colors.append(Color(tone, alpha * (1.0 - age / burn_time)))
			draw_polyline_colors(local, colors, radius * width)
