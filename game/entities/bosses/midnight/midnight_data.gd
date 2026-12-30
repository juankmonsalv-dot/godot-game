class_name MidnightData
extends StagedBossData
## Medianoche: a broken clock. Everything it does happens when an hour strikes.

@export_group("Clock")
## Seconds between strokes in the first phase.
@export_range(1.0, 20.0) var hour_time: float = 2.9
## The dial is the only safe ground: outside it the ship gets hurt. Radius in each phase.
@export var dial_radii: PackedFloat32Array = [460.0, 410.0, 360.0]
## Radius it starts from, and how fast it closes (pixels per second, slower than the ship).
@export_range(100.0, 3000.0) var dial_start_radius: float = 1000.0
@export_range(1.0, 1000.0) var dial_close_speed: float = 130.0
@export_range(0, 6000) var outside_damage: int = 60
## Seconds outside before the first hit, and between hits.
@export_range(0.1, 10.0) var outside_grace: float = 0.8
@export_range(0.1, 10.0) var outside_interval: float = 1.2
## Seconds it stands still after the twelfth stroke, and what a hit counts then.
@export_range(0.5, 20.0) var rest_time: float = 5.0
@export_range(1.0, 10.0) var rest_damage: float = 2.0

@export_group("Attacks")
@export_range(1, 60) var needles: int = 9
@export_range(60.0, 1000.0) var needle_distance: float = 300.0
@export_range(10.0, 180.0) var hand_degrees: float = 70.0
@export_range(0, 6000) var hand_damage: int = 60
