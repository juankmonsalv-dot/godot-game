class_name CardData
extends Resource
## One card definition. Balance numbers live in the .tres files of game/data/cards/.

enum CardType { ATTACK, DEFENSE, MOVEMENT, POWER, UTILITY }
enum Rarity { COMMON, UNCOMMON, RARE }

const DURATION_REST_OF_FLOOR: float = -1.0

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export_range(0, 3) var cost: int = 1
@export var card_type: CardType = CardType.ATTACK
@export var rarity: Rarity = Rarity.COMMON
@export var effects: Array[CardEffect] = []
@export_group("Reuse")
## Times the card can be played before it goes to the discard pile. 1 = once.
@export_range(1, 9) var uses: int = 1
## Seconds the slot waits between two uses of the same card (only while uses are left).
@export_range(0.0, 60.0, 0.1) var cooldown: float = 0.0
## After its last use this copy leaves the deck until the next floor, so a
## floor-long effect cannot be drawn and stacked again by the same copy.
@export var once_per_floor: bool = false


## How long one play keeps the card "active": 0 = instant,
## DURATION_REST_OF_FLOOR = until the floor ends, > 0 = seconds (longest effect).
func get_effect_duration() -> float:
	var longest: float = 0.0
	for effect: CardEffect in effects:
		var seconds: float = effect.get_duration() if effect != null else 0.0
		if seconds < 0.0:
			return DURATION_REST_OF_FLOOR
		longest = maxf(longest, seconds)
	return longest


## Short reuse line for the UI, in Spanish: "3 usos · recarga 4 s". "" for one-use cards.
func get_reuse_text() -> String:
	if uses <= 1:
		return ""
	var text: String = "%d usos" % uses
	if cooldown > 0.0:
		text += " · recarga %s s" % String.num(cooldown, 1).trim_suffix(".0").replace(".", ",")
	return text


## True when a play gives hull back (such a card can never be paid with hull).
func repairs_hull() -> bool:
	for effect: CardEffect in effects:
		if effect is HealEffect:
			return true
	return false


## Applies every effect of the card to the target (the player node).
func play(target: Node, buffs: StatBuffs) -> void:
	for effect: CardEffect in effects:
		effect.apply(target, buffs)
