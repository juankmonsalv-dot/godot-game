class_name ShipAbility
extends Resource
## A ship's own ability (Espacio / clic derecho), separate from the cards:
## no energy, only a cooldown. Subclasses override activate().
## Sound: "ship_ability_<id>" in the sound bank.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var cooldown: float = 6.0
@export var color: Color = Color(0.45, 0.85, 1.0)


## Does the ability once. Returns false when it could not (the controller
## then keeps it ready).
func activate(_controller: ShipAbilityController) -> bool:
	push_warning("ShipAbility.activate() not implemented in %s" % resource_path)
	return false


func get_sound_id() -> StringName:
	return StringName("ship_ability_" + String(id))
