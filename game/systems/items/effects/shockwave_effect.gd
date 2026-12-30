class_name ShockwaveEffect
extends ItemEffect
## A shockwave around the ship when something happens: a card is played
## (Descarga) or the ship takes damage (Onda de rechazo). See Shockwave.

enum Trigger { CARD_PLAYED, DAMAGE_TAKEN }

@export var trigger: Trigger = Trigger.CARD_PLAYED
@export var radius: float = 200.0
@export var damage: int = 30
## Extra damage per energy point of the card played (CARD_PLAYED only).
@export var damage_per_card_cost: int = 0
@export var clears_bullets: bool = false
@export var color: Color = Color(0.5, 0.8, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return ShockwaveNode.new()
