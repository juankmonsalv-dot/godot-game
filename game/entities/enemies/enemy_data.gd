class_name EnemyData
extends Resource
## Balance data for one enemy type. Create new types as .tres files in game/data/enemies/.

enum Behavior {
	CHASE,   ## Flies straight at the target (optionally weaving side to side).
	ORBIT,   ## Circles the target while slowly closing in.
	RANGED,  ## Keeps its distance, strafes and shoots at the target.
}

## Placeholder art, independent of the behavior.
enum Look {
	DART,     ## Triangle pointing forward.
	DIAMOND,  ## Rhombus.
	BLOB,     ## Soft elongated blob (leeches).
	TURRET,   ## Hexagon with a barrel; glows while charging a shot.
}

@export var id: StringName = &"enemy"
@export var behavior: Behavior = Behavior.CHASE
@export var look: Look = Look.DART
@export_range(1, 1000) var max_health: int = 1
@export_range(0.0, 1000.0) var speed: float = 120.0
@export_range(0, 100) var contact_damage: int = 1
@export_range(4.0, 128.0) var radius: float = 14.0
@export var color: Color = Color(1.0, 0.3, 0.3)

@export_group("Chase")
## Side-to-side sway in pixels while chasing (0 = straight line). Harder to hit.
@export_range(0.0, 200.0) var weave_amplitude: float = 0.0
## Sways per second.
@export_range(0.0, 10.0) var weave_frequency: float = 2.0

@export_group("Orbit")
## Angular speed in radians per second (ORBIT only).
@export var orbit_angular_speed: float = 1.5
## How fast the orbit radius shrinks, in pixels per second (ORBIT only).
@export var orbit_close_in_speed: float = 25.0

@export_group("Ranged")
## Distance to the target it tries to hold (pixels).
@export_range(0.0, 2000.0) var preferred_distance: float = 400.0
## Inside preferred_distance ± this it stops approaching or retreating and only strafes.
@export_range(0.0, 500.0) var distance_tolerance: float = 60.0
## Sideways speed around the target (pixels per second).
@export_range(0.0, 1000.0) var strafe_speed: float = 50.0
## Only shoots when the target is closer than this (pixels).
@export_range(0.0, 3000.0) var fire_range: float = 700.0
## Seconds between shots.
@export_range(0.1, 30.0) var fire_interval: float = 2.0
## Seconds it glows before each shot, so the player can react.
@export_range(0.0, 5.0) var fire_windup: float = 0.4
## Bullets per shot, fanned out over burst_spread_degrees.
@export_range(1, 16) var burst_count: int = 1
@export_range(0.0, 180.0) var burst_spread_degrees: float = 0.0
@export_range(10.0, 3000.0) var projectile_speed: float = 320.0
@export_range(0, 100) var projectile_damage: int = 1
@export_range(0.1, 10.0) var projectile_lifetime: float = 3.0
@export var projectile_color: Color = Color(1.0, 0.55, 0.2)

@export_group("Split")
## When the player kills it, these appear where it died. Empty = no split.
## Must be a different type (a type that splits into itself is ignored).
@export var split_into: EnemyData
@export_range(0, 16) var split_count: int = 2


func splits() -> bool:
	return split_into != null and split_into != self and split_count > 0


func is_ranged() -> bool:
	return behavior == Behavior.RANGED
