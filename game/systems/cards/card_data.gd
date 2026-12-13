class_name CardData
extends Resource
## One card definition. Balance numbers live in the .tres files of game/data/cards/.

enum CardType { ATTACK, DEFENSE, MOVEMENT, POWER, UTILITY }
enum Rarity { COMMON, UNCOMMON, RARE }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export_range(0, 3) var cost: int = 1
@export var card_type: CardType = CardType.ATTACK
@export var rarity: Rarity = Rarity.COMMON
@export var effects: Array[CardEffect] = []


## Applies every effect of the card to the target (the player node).
func play(target: Node, buffs: StatBuffs) -> void:
	for effect: CardEffect in effects:
		effect.apply(target, buffs)
