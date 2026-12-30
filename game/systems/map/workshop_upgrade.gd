class_name WorkshopUpgrade
extends Resource
## One stat service of the workshop (engines, fire rate...): a permanent
## StatModifier on the ship or on its cards, with a price.
## Add a service: a new entry in data/map/workshop.tres, no code.

enum Target { SHIP, CARDS }

@export var id: StringName = &""
## Button title, in Spanish.
@export var title: String = ""
## What it does, in Spanish, e.g. "+12 % de velocidad".
@export var effect_text: String = ""
@export var color: Color = Color.WHITE
@export var target: Target = Target.SHIP
@export var modifier: StatModifier
## Grows with the floor like the other services (Workshop.price_per_floor).
@export var price: int = 40
## True = it can be paid only once in the whole run.
@export var once_per_run: bool = false
## Formats the current and the next value ("" = not shown), e.g. "%.1f disparos/s".
@export var value_format: String = ""


## The node the modifier changes, null if there is none.
func get_target(player: Player, card_hand: CardHand) -> Node:
	return player if target == Target.SHIP else card_hand


func apply(player: Player, card_hand: CardHand) -> bool:
	var node: Node = get_target(player, card_hand)
	if node == null or modifier == null:
		return false
	modifier.apply(node)
	return true


## "4.0 → 4.5 disparos/s": what the ship has now and after paying.
func describe_change(player: Player, card_hand: CardHand) -> String:
	var node: Node = get_target(player, card_hand)
	if value_format == "" or node == null or modifier == null or not (modifier.stat in node):
		return ""
	var now: float = float(node.get(modifier.stat))
	var next: float = now * (1.0 + modifier.percent) + modifier.flat
	var number: String = value_format.get_slice(" ", 0)
	return "%s → %s" % [(number % now).replace(".", ","), (value_format % next).replace(".", ",")]
