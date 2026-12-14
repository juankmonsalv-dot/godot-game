class_name RunCondition
extends Resource
## A lasting consequence of a decision: a curse, a blessing or a change to the
## next floors. The DecisionDirector keeps the active ones and applies them.
## Wave numbers multiply the floor's own numbers while the condition lasts.
## Ship and card hand modifiers are permanent: they are applied once, when the
## condition is gained, whatever `floors` says.

@export var id: StringName = &""
## Shown in the list of active effects (Spanish).
@export var display_name: String = ""
@export_multiline var description: String = ""
## Curses are shown in red in the list.
@export var is_curse: bool = false
## Floors it lasts, counting the next one. 0 = the rest of the run.
@export_range(0, 99) var floors: int = 1

@export_group("Enemies")
@export_range(0.1, 10.0) var enemy_health_multiplier: float = 1.0
@export_range(0.1, 10.0) var enemy_damage_multiplier: float = 1.0
@export_range(0.1, 5.0) var enemy_speed_multiplier: float = 1.0
## Added to the floor's chance of elite variants (EnemyAffix). If the floor has
## no variants of its own, `affixes` are used.
@export_range(0.0, 1.0) var affix_chance_bonus: float = 0.0
@export var affixes: Array[EnemyAffix] = []
## Added to WaveSpawner.extra_squad_chance during the floor.
@export_range(0.0, 1.0) var extra_squad_chance: float = 0.0

@export_group("Reward of the floor")
## Multiplies the floor's money and minerals.
@export_range(0.0, 10.0) var loot_multiplier: float = 1.0
## Extra items in the item offer after the floor.
@export_range(0, 5) var bonus_items: int = 0
## ItemData.Rarity (0 filler, 1 upgrade, 2 key, 3 legendary).
@export_range(0, 3) var bonus_item_min_rarity: int = 0

@export_group("Permanent")
## Applied once to the ship (max_hp, move_speed, attack_speed, damage...).
@export var ship_modifiers: Array[StatModifier] = []
## Applied once to the card hand (max_energy, starting_energy, seconds_per_energy).
@export var hand_modifiers: Array[StatModifier] = []


func changes_wave() -> bool:
	return enemy_health_multiplier != 1.0 or enemy_damage_multiplier != 1.0 \
			or enemy_speed_multiplier != 1.0 or affix_chance_bonus > 0.0


func changes_reward() -> bool:
	return loot_multiplier != 1.0 or bonus_items > 0


## Floor-limited and has nothing left to do once applied: not listed.
func is_instant() -> bool:
	return not changes_wave() and not changes_reward() and extra_squad_chance <= 0.0
