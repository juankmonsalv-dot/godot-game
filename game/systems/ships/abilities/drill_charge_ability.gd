class_name DrillChargeAbility
extends ShipAbility
## Taladro "Embestida": the ship charges straight where it aims. The drills
## hurt each enemy once, break asteroids and stop every hit meanwhile; each
## kill takes seconds off the cooldown (DrillCharge does the work).

@export var charge_speed: float = 900.0
@export var charge_seconds: float = 0.45
## Already in the ×3 scale (Balance.DAMAGE_UNIT).
@export var damage: int = 150
@export var refund_seconds: float = 1.5


func activate(controller: ShipAbilityController) -> bool:
	var player: Player = controller.player
	if player == null:
		return false
	var charge := DrillCharge.new()
	charge.controller = controller
	charge.ability = self
	player.add_child(charge)
	return true
