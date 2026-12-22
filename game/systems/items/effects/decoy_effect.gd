class_name DecoyEffect
extends ItemEffect
## Señuelo: using the ability leaves a hologram that enemies chase and shoot.

@export var duration: float = 3.0
@export var color: Color = Color(0.37, 0.72, 1.0)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var hologram: Node2D
	var time_left: float = 0.0


	func _setup() -> void:
		set_process(false)
		var ability: ShipAbilityController = get_ability()
		if ability != null and spawner != null:
			ability.ability_used.connect(func(_used: ShipAbility) -> void: deploy())
			spawner.wave_cleared.connect(_remove.unbind(1))


	func deploy() -> void:
		# In events where enemies go for something else (the core) it does nothing.
		var target: Node2D = spawner.get_target()
		if not spawner.is_running or (target != player and target != hologram):
			return
		_remove()
		hologram = Node2D.new()
		var body: Node = player.get_node_or_null(^"Body")
		if body != null:
			var copy: Node2D = body.duplicate() as Node2D
			copy.visible = true
			hologram.add_child(copy)
		hologram.modulate = Color((effect as DecoyEffect).color.lightened(0.45) * 1.5, 0.6)
		player.get_parent().add_child(hologram)
		hologram.global_transform = player.global_transform
		spawner.set_target(hologram)
		time_left = (effect as DecoyEffect).duration
		set_process(true)
		play_item_sound(&"item_decoy_projector")


	func _process(delta: float) -> void:
		time_left -= delta
		if time_left <= 0.0 or not is_instance_valid(hologram):
			_remove()
			return
		# Flickers, faster when it is about to go out.
		var speed: float = 40.0 if time_left < 0.8 else 14.0
		hologram.modulate.a = 0.55 + 0.2 * sin(time_left * speed)


	func _remove() -> void:
		set_process(false)
		if not is_instance_valid(hologram):
			return
		if is_instance_valid(spawner) and spawner.get_target() == hologram and is_instance_valid(player):
			spawner.set_target(player)
		hologram.queue_free()
		hologram = null


	func _exit_tree() -> void:
		if is_instance_valid(hologram):
			hologram.queue_free()
