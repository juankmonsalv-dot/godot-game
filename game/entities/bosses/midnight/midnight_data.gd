class_name MidnightData
extends StagedBossData
## Medianoche: a broken clock. Everything it does happens when an hour strikes.

@export_group("Clock")
## Seconds between strokes in the first phase.
@export_range(1.0, 20.0) var hour_time: float = 2.9
@export_range(100.0, 2000.0) var dial_radius: float = 460.0
## Seconds it stands still after the twelfth stroke, and what a hit counts then.
@export_range(0.5, 20.0) var rest_time: float = 5.0
@export_range(1.0, 10.0) var rest_damage: float = 2.0

@export_group("Attacks")
@export_range(1, 60) var needles: int = 9
@export_range(60.0, 1000.0) var needle_distance: float = 300.0
@export_range(10.0, 180.0) var hand_degrees: float = 70.0
@export_range(0, 100) var hand_damage: int = 1
