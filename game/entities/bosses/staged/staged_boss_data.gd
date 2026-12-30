class_name StagedBossData
extends BossData
## Balance shared by the theme bosses of issue 308 (StagedBoss).

@export_group("Body")
@export_range(8.0, 200.0) var body_radius: float = 58.0
## Drifts toward the ship at this speed (pixels per second) and stops this far from it.
@export_range(0.0, 600.0) var move_speed: float = 45.0
@export_range(0.0, 1000.0) var keep_distance: float = 300.0
## Seconds between the end of an attack and the next one.
@export_range(0.1, 10.0) var attack_pause: float = 1.2
