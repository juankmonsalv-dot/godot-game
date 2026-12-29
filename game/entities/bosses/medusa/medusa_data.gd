class_name MedusaData
extends StagedBossData
## Medusa de Nebulosa: hides in the fog, where hits do little. Her pulse shows her.

@export_group("Fog")
## Share of the damage she takes while hidden.
@export_range(0.0, 1.0) var hidden_damage: float = 0.35
@export_range(0.5, 20.0) var reveal_time: float = 3.2
@export_range(0, 10) var clouds: int = 3
@export_range(20.0, 600.0) var cloud_radius: float = 150.0
## Card energy lost per second inside a cloud.
@export_range(0.0, 20.0) var energy_drain: float = 1.0

@export_group("Attacks")
@export_range(10.0, 1000.0) var pulse_speed: float = 230.0
@export_range(50.0, 3000.0) var pulse_reach: float = 760.0
@export_range(20.0, 180.0) var pulse_gap_degrees: float = 75.0
@export_range(0.2, 5.0) var lightning_windup: float = 1.0
@export_range(0.5, 30.0) var jam_seconds: float = 4.0
