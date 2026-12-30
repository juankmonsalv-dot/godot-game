class_name DredgerData
extends StagedBossData
## Draga Carroñera: sucks the ship and scrap in. The scrap it swallows is armor.

@export_group("Suction")
@export_range(0.2, 5.0) var suction_windup: float = 0.9
@export_range(0.5, 10.0) var suction_time: float = 2.8
@export_range(10.0, 180.0) var suction_degrees: float = 55.0
@export_range(50.0, 2000.0) var suction_reach: float = 720.0
## Pull on the ship (pixels per second); less than the ship's own speed.
@export_range(0.0, 1000.0) var suction_pull: float = 120.0
## What a hit counts while the hatch is open.
@export_range(1.0, 10.0) var open_damage: float = 2.0

@export_group("Scrap")
@export_range(0, 20) var scraps: int = 4
@export_range(10, 10000) var scrap_health: int = 60
@export_range(10.0, 1000.0) var scrap_speed: float = 190.0
@export_range(0, 10000) var scrap_shield: int = 100
@export_range(0, 50000) var max_shield: int = 400

@export_group("Shotgun")
@export_range(1, 40) var fan_bullets: int = 7
@export_range(5.0, 180.0) var fan_degrees: float = 62.0
