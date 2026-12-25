class_name WhiteNoiseEffect
extends ItemEffect
## Ruido blanco: some enemy bullets fall apart in static halfway.

@export_range(0.0, 1.0) var chance: float = 0.1


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		if spawner != null:
			spawner.get_projectile_pool().fizzle_chance += (effect as WhiteNoiseEffect).chance


	func _exit_tree() -> void:
		if is_instance_valid(spawner) and is_instance_valid(spawner.get_projectile_pool()):
			spawner.get_projectile_pool().fizzle_chance -= (effect as WhiteNoiseEffect).chance
