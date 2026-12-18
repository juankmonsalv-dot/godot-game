class_name CardEffectsAbility
extends ShipAbility
## An ability made of card effects (StatBuffEffect, IntangibleEffect...): they
## go through the CardHand's StatBuffs like a played card, so they undo the same way.

@export var effects: Array[CardEffect] = []


func activate(controller: ShipAbilityController) -> bool:
	if controller.player == null:
		return false
	var buffs: StatBuffs = controller.get_buffs()
	for effect: CardEffect in effects:
		if effect != null:
			effect.apply(controller.player, buffs)
	return true
