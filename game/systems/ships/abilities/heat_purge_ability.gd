class_name HeatPurgeAbility
extends ShipAbility
## Reactor "Purga": lets all the heat out in a blast. The hotter the ship, the
## harder and wider it hits. It also unlocks an overheated ship.

const MIN_HEAT: float = 0.1

## Damage and radius with the ship cold and at full heat (×3 damage scale).
@export var min_damage: float = 30.0
@export var max_damage: float = 240.0
@export var min_radius: float = 110.0
@export var max_radius: float = 230.0


func activate(controller: ShipAbilityController) -> bool:
	var player: Player = controller.player
	if player == null:
		return false
	for child: Node in player.get_children():
		if child is HeatCore:
			if (child as HeatCore).heat < MIN_HEAT:
				return false
			var heat: float = (child as HeatCore).vent()
			Shockwave.blast(controller.spawner, player.get_parent(), player.global_position,
					lerpf(min_radius, max_radius, heat), roundi(lerpf(min_damage, max_damage, heat)), false, color)
			return true
	return false
