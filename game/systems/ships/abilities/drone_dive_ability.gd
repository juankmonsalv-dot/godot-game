class_name DroneDiveAbility
extends ShipAbility
## Enjambre "Al ataque": the drones stop orbiting and ram whatever the ship
## aims at for a while (SwarmDrones.dive).

@export var dive_seconds: float = 3.0
## Damage of each ram, as a share of the ship's damage.
@export var ram_ratio: float = 1.0


func activate(controller: ShipAbilityController) -> bool:
	var player: Player = controller.player
	if player == null:
		return false
	for child: Node in player.get_children():
		if child is SwarmDrones:
			(child as SwarmDrones).dive(dive_seconds, player.damage * ram_ratio)
			return true
	return false
