class_name RunCondition
extends Resource
## A lasting consequence of a decision: a curse, a blessing or a change to the
## next floors. The DecisionDirector keeps the active ones and applies them.
## Wave numbers multiply the floor's own numbers while the condition lasts.
## Ship and card hand modifiers are permanent: they are applied once, when the
## condition is gained, whatever `floors` says.
## Cursed items (ItemData.curses) bring conditions too: they start when the
## item is picked up and use the "Item curses" rules below.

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

## Every enemy of the floor gets this variant (Titán...). Bosses are not changed.
@export var forced_affix: EnemyAffix
## Added to the variant chance once per floor the condition has been active
## (0.1 = +10 % the first floor, +20 % the second...). Uses `affixes` like
## affix_chance_bonus.
@export_range(0.0, 1.0) var affix_chance_per_floor: float = 0.0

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


@export_group("Item curses")
## Seconds to clear each floor. In time: the floor's loot is multiplied by
## `time_limit_reward_multiplier`. Too late: `reinforcement_squads` squads of
## the floor arrive at once.
@export_range(0.0, 600.0) var time_limit: float = 0.0
@export_range(1.0, 10.0) var time_limit_reward_multiplier: float = 1.0
@export_range(0, 10) var reinforcement_squads: int = 0
## Bosses spawn with this much health.
@export_range(0.1, 10.0) var boss_health_multiplier: float = 1.0
## Free items when a boss falls, of at least `boss_reward_min_rarity`
## (ItemData.Rarity: 0 filler ... 3 legendary).
@export_range(0, 5) var boss_reward_items: int = 0
@export_range(0, 3) var boss_reward_min_rarity: int = 3
## Max hull lost every `max_hull_loss_every` floors (counted from when the
## condition started).
@export_range(0, 600) var max_hull_loss: int = 0
@export_range(0, 20) var max_hull_loss_every: int = 0


func changes_wave() -> bool:
	return enemy_health_multiplier != 1.0 or enemy_damage_multiplier != 1.0 \
			or enemy_speed_multiplier != 1.0 or affix_chance_bonus > 0.0 \
			or forced_affix != null or affix_chance_per_floor > 0.0


## Rules the director runs during and after floors (item curses).
func has_floor_rules() -> bool:
	return time_limit > 0.0 or boss_health_multiplier != 1.0 or boss_reward_items > 0 \
			or (max_hull_loss > 0 and max_hull_loss_every > 0)


func changes_reward() -> bool:
	return loot_multiplier != 1.0 or bonus_items > 0


## Floor-limited and has nothing left to do once applied: not listed.
func is_instant() -> bool:
	return not changes_wave() and not changes_reward() and extra_squad_chance <= 0.0 \
			and not has_floor_rules()
