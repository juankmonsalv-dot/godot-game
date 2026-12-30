class_name EndlessConfig
extends Resource
## Rules of the endless floors after a win (data/endless/endless_config.tres).
## They get harder with tougher ships, variants, mixed fleets and curses, never
## with more ships: floor 19 already fields about 200.

## Regular floors are copies of one of these, picked at random.
@export var wave_templates: Array[WaveData] = []
## Boss floors are copies of this one (its squads and timing).
@export var boss_template: WaveData
@export var bosses: Array[BossData] = []
## Curses offered at the start of every leg (permanent, floors = 0).
@export var curses: Array[RunCondition] = []
## Route map of each leg.
@export var map_generator: MapGenerator

## Chance that a boss floor brings a guest (EndlessRun.guest_boss: a saved Echo) as
## one of its bosses, and its health compared with an Echo of a normal run.
@export_range(0.0, 1.0) var guest_boss_chance: float = 0.25
@export_range(0.1, 10.0) var guest_boss_health: float = 1.5

@export_group("Legs")
## Floors per leg; the last one has the boss. A new leg brings a curse and two factions.
@export_range(2, 20) var leg_floors: int = 5
@export_range(1, 6) var curse_choices: int = 3
## First boss floor whose bosses come in pairs.
@export var pairs_from_floor: int = 30

@export_group("Difficulty")
## Health and boss health are multiplied by this once per floor of depth.
@export_range(1.0, 2.0) var health_growth: float = 1.12
@export_range(0.0, 1.0) var damage_per_floor: float = 0.08
@export_range(0.0, 0.1) var speed_per_floor: float = 0.006
@export_range(1.0, 2.0) var max_speed_multiplier: float = 1.25
@export_range(0.0, 1.0) var affix_chance: float = 0.15
@export_range(0.0, 0.2) var affix_chance_per_floor: float = 0.015
@export_range(0.0, 1.0) var max_affix_chance: float = 0.6
## Bullet speed, fire rate and chance of aiming ahead of the ship: value at the
## win, what each floor adds and where it stops.
@export_range(0.5, 5.0) var projectile_speed: float = 1.15
@export_range(0.0, 0.2) var projectile_speed_per_floor: float = 0.02
@export_range(0.5, 5.0) var max_projectile_speed: float = 1.8
@export_range(0.5, 5.0) var fire_rate: float = 1.2
@export_range(0.0, 0.2) var fire_rate_per_floor: float = 0.03
@export_range(0.5, 5.0) var max_fire_rate: float = 2.2
@export_range(0.0, 1.0) var predictive_chance: float = 0.2
@export_range(0.0, 0.2) var predictive_chance_per_floor: float = 0.02
@export_range(0.0, 1.0) var max_predictive_chance: float = 0.75
## Squad size of every regular floor (WaveData.squad_size). Does not grow.
@export_range(0.1, 2.0) var squad_size: float = 1.25
## Health of a lone boss before the growth, whichever boss it is.
@export_range(10, 1000000) var boss_health: int = 40000
## Health of each boss of a pair, as a part of a lone one.
@export_range(0.1, 1.0) var pair_health: float = 0.6
