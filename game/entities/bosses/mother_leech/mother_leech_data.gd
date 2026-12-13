class_name MotherLeechData
extends BossData
## Mother leech: a huge leech that splits in two at each phase (1 → 2 → 4).
## Its health is shared by every body: the bar is the sum of all of them.

@export_group("Body")
## Radius of the whole mother. Each split body is smaller (same total area).
@export_range(8.0, 200.0) var body_radius: float = 62.0
@export_range(0.0, 1000.0) var speed: float = 70.0
## Every split makes bodies this much faster (0.3 → +30 % per split).
@export_range(0.0, 2.0) var split_speed_bonus: float = 0.3
## Side-to-side sway while chasing, like the small leeches.
@export_range(0.0, 200.0) var weave_amplitude: float = 40.0
@export_range(0.0, 10.0) var weave_frequency: float = 0.6
## Speed at which the halves fly apart when splitting.
@export_range(0.0, 2000.0) var split_push: float = 380.0

@export_group("Lunge")
## Seconds between charges of each body (shorter in later phases).
@export_range(0.5, 30.0) var lunge_interval: float = 4.5
## Seconds the charge lane glows before the body dashes along it.
@export_range(0.1, 5.0) var lunge_windup: float = 0.9
@export_range(10.0, 3000.0) var lunge_speed: float = 720.0
@export_range(10.0, 2000.0) var lunge_distance: float = 440.0

@export_group("Brood")
## Small enemy it spits out. Empty = never.
@export var brood_enemy: EnemyData
@export_range(0, 16) var brood_count: int = 3
@export_range(0.5, 60.0) var brood_interval: float = 8.0
@export_range(0.1, 5.0) var brood_windup: float = 1.0
