class_name DecisionOutcome
extends Resource
## One possible result of a choice. A choice with several outcomes picks one
## at random by `weight` (haggling, gambling). Every field is optional.

@export_range(0.0, 100.0) var weight: float = 1.0
## What happened, shown after choosing (Spanish). The director adds a line per
## gain or loss below it.
@export_multiline var text: String = ""

@export_group("Money and hull")
@export var money: int = 0
## Fraction of the money the player has: 1.0 doubles it, -1.0 loses it all.
@export_range(-1.0, 10.0) var money_fraction: float = 0.0
## Positive heals, negative damages (never below 1 hull).
@export var hull: int = 0
@export var full_repair: bool = false
@export var max_hull: int = 0

@export_group("Cards and items")
## Random cards from the reward pool, added to the deck.
@export_range(0, 5) var cards: int = 0
## CardData.Rarity (0 common, 1 uncommon, 2 rare).
@export_range(0, 2) var card_min_rarity: int = 0
## Random items the player does not have yet, added at once.
@export_range(0, 5) var items: int = 0
## ItemData.Rarity (0 filler, 1 upgrade, 2 key, 3 legendary).
@export_range(0, 3) var item_min_rarity: int = 0

@export_group("Lasting")
@export var conditions: Array[RunCondition] = []
## Starts this quest chain on the run map (QuestDirector). Say so in `text`.
@export var start_quest: QuestData
