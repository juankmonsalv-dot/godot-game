class_name CargoNetEffect
extends ItemEffect
## Red de carga: scrap lasts longer and what is left flies to the ship when the
## floor is cleared.

@export var lifetime_multiplier: float = 2.0


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		if inventory.scrap_field == null:
			return
		inventory.scrap_field.lifetime *= (effect as CargoNetEffect).lifetime_multiplier
		if spawner != null:
			spawner.wave_cleared.connect(_on_wave_cleared)


	func _on_wave_cleared(_wave: WaveData) -> void:
		if inventory.scrap_field.get_count() > 0:
			inventory.scrap_field.gather_all()
			play_item_sound(&"item_cargo_net")
