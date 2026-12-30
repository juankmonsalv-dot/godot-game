class_name EnemyAffix
extends Resource
## A variant on top of any regular enemy type: the same enemy, tuned up
## (Overcharged = faster, Kamikaze = dives at the ship and explodes, Titan =
## big and tough). Catalog in game/data/enemies/affixes/.
## A squad line can force one (SquadMember.affix) and a floor can roll them
## at random (WaveData.affix_chance + WaveData.affixes).

@export var id: StringName = &"affix"
## Shown in tools and sandboxes, e.g. "Sobrecargado".
@export var display_name: String = ""
## Outline and spark color that tells the player it is a variant.
@export var aura_color: Color = Color(1.0, 1.0, 1.0)

@export_group("Stats")
@export_range(0.1, 10.0) var health_multiplier: float = 1.0
@export_range(0.1, 5.0) var speed_multiplier: float = 1.0
## Shots come this much more often (2 = twice as often).
@export_range(0.1, 5.0) var fire_rate_multiplier: float = 1.0
## Body and hitbox size.
@export_range(0.25, 4.0) var size_multiplier: float = 1.0
@export_range(-600, 600) var contact_damage_bonus: int = 0
## Extra bullets in a ring when the player kills it.
@export_range(0, 32) var death_burst_bonus: int = 0

@export_group("Nature")
## Ignores natural hazards (black hole pull and horizon, ...).
@export var nature_immune: bool = false

@export_group("Kamikaze")
## Ignores its own behavior: flies at the ship, speeding up, and explodes
## (ring of bullets) when it touches it or is shot down.
@export var kamikaze: bool = false
## Speed it reaches after kamikaze_ramp_time, as a multiple of its speed.
@export_range(1.0, 10.0) var kamikaze_top_speed: float = 2.6
@export_range(0.1, 10.0) var kamikaze_ramp_time: float = 1.6
## Turning limit while diving (radians per second): a late sidestep dodges it.
@export_range(0.1, 20.0) var kamikaze_turn_rate: float = 2.6
@export_range(0, 32) var kamikaze_burst_count: int = 8
