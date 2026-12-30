class_name UnknownSourceData
extends StagedBossData
## Fuente Desconocida: replays attacks of other bosses. Before each one, a
## magenta picture shows which. Its antennas give it health back.

@export_group("Antennas")
@export_range(10, 100000) var antenna_health: int = 1100
## Health per second that each standing antenna gives back, never past the start of the phase.
@export_range(0.0, 2000.0) var antenna_heal: float = 70.0
@export_range(1.0, 60.0) var antenna_return: float = 16.0
@export_range(50.0, 1000.0) var antenna_distance: float = 330.0

@export_group("Replays")
@export_range(0.2, 5.0) var hammer_windup: float = 1.15
@export_range(20.0, 400.0) var hammer_radius: float = 135.0
@export_range(0.2, 5.0) var anchor_windup: float = 1.0
@export_range(3, 60) var litany_count: int = 14
## Phase 2: seconds until the same attack lands again on the same spot.
@export_range(0.2, 5.0) var repeat_delay: float = 1.1
