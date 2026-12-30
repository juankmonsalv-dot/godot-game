class_name ForgeData
extends BossData
## Forja Titán: a walking smith that builds turrets. Its hammer lands where the
## ship is; right after each blow the furnace is open and takes more damage.
## Breaking a belt stops the turrets of that side for good.

@export_group("Body")
@export_range(8.0, 200.0) var body_radius: float = 50.0
@export_range(0.0, 500.0) var speed: float = 48.0
@export_range(50.0, 1000.0) var preferred_distance: float = 330.0
@export_range(0.1, 10.0) var attack_pause: float = 1.5

@export_group("Hammer")
@export_range(0.1, 5.0) var hammer_windup: float = 1.15
@export_range(20.0, 400.0) var hammer_radius: float = 115.0
@export_range(0, 600) var hammer_damage: int = 120
## Bullets of each shockwave ring, rings per blow and seconds between them.
@export_range(1, 60) var wave_bullets: int = 14
@export_range(1, 5) var wave_count: int = 2
@export_range(0.05, 2.0) var wave_delay: float = 0.4
## Seconds the hammer stays on the ground: the furnace takes `open_damage` times more.
@export_range(0.1, 10.0) var open_time: float = 2.2
@export_range(1.0, 5.0) var open_damage: float = 2.0
## Phase 3: always at least this open.
@export_range(1.0, 5.0) var last_phase_damage: float = 1.4

@export_group("Belts")
@export var turret_enemy: EnemyData
@export_range(10, 100000) var belt_health: int = 2600
@export_range(1.0, 60.0) var belt_interval: float = 8.0
@export_range(0, 50) var turret_limit: int = 5

@export_group("Slag")
@export_range(0, 10) var slag_count: int = 3
@export_range(10.0, 300.0) var slag_radius: float = 58.0
@export_range(0.1, 5.0) var slag_windup: float = 0.9
@export_range(0.5, 20.0) var slag_time: float = 4.5
@export_range(0, 600) var slag_damage: int = 60

@export_group("Open furnace")
@export_range(1, 40) var fan_count: int = 9
@export_range(10.0, 360.0) var fan_spread_degrees: float = 100.0
