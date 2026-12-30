class_name BloodPactAbility
extends ShipAbility
## Cultista "Pacto de sangre": pays hull (never the last point) for a while of
## extra damage, and kills give the hull back (BloodRite).

@export var hull_price: int = 60
@export var pact_seconds: float = 5.0
## 1.0 = +100 % damage.
@export var damage_bonus: float = 1.0
@export var kills_per_heal: int = 8


func activate(controller: ShipAbilityController) -> bool:
	var player: Player = controller.player
	if player == null or not player.pay_hull(hull_price):
		return false
	controller.get_buffs().add_buff(player, &"damage", 0.0, damage_bonus, pact_seconds)
	for child: Node in player.get_children():
		if child is BloodRite:
			(child as BloodRite).start_pact(pact_seconds, kills_per_heal, controller.spawner)
	return true
