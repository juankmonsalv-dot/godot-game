class_name QuestData
extends Resource
## A quest chain played on the run map: 2-4 steps, each one a portal of the
## following floors that the QuestDirector marks for the player. Clearing
## every marked floor in a row gives `reward_item`. Flying through any other
## portal (or dying) loses the trail. New quests are a .tres in
## game/data/quests/, started from a DecisionOutcome.start_quest.

@export var id: StringName = &""
@export var title: String = "Misión"
## Neon color of the quest (banners; the map may use it for the portal).
@export var color: Color = Color(1.0, 0.78, 0.2)
@export var steps: Array[QuestStep] = []

@export_group("Reward")
## Given when the last step is done. If the player already has it, a random
## item of the same rarity instead, or `fallback_money` when none is left.
@export var reward_item: ItemData
@export var fallback_money: int = 100
@export_multiline var complete_text: String = ""
@export_multiline var fail_text: String = ""
