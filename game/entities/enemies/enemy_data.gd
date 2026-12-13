class_name EnemyData
extends Resource
## Balance data for one enemy type. Create new types as .tres files in game/data/enemies/.

enum Behavior {
	CHASE,  ## Flies straight at the target.
	ORBIT,  ## Circles the target while slowly closing in.
}

@export var id: StringName = &"enemy"
@export var behavior: Behavior = Behavior.CHASE
@export_range(1, 1000) var max_health: int = 1
@export_range(0.0, 1000.0) var speed: float = 120.0
@export_range(0, 100) var contact_damage: int = 1
@export_range(4.0, 128.0) var radius: float = 14.0
@export var color: Color = Color(1.0, 0.3, 0.3)
@export_group("Orbit")
## Angular speed in radians per second (ORBIT only).
@export var orbit_angular_speed: float = 1.5
## How fast the orbit radius shrinks, in pixels per second (ORBIT only).
@export var orbit_close_in_speed: float = 25.0
