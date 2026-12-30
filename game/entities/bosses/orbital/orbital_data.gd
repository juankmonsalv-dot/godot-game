class_name OrbitalData
extends StagedBossData
## Sierpe Orbital: a chain of gears behind a head. Breaking a gear cuts the
## chain: the tail goes on alone, faster. The head is armored until enough break.

@export_group("Chain")
@export_range(1, 30) var segments: int = 9
@export_range(8.0, 100.0) var segment_radius: float = 26.0
@export_range(10.0, 200.0) var spacing: float = 58.0
## Health of each gear. It also counts for the boss.
@export_range(10, 100000) var segment_health: int = 1900
@export_range(0, 30) var breaks_to_open_head: int = 3
@export_range(10.0, 2000.0) var crawl_speed: float = 170.0
@export_range(0.1, 20.0) var turn_speed: float = 1.7
## Speed of a loose tail, times crawl_speed.
@export_range(0.5, 5.0) var loose_speed: float = 1.25

@export_group("Attacks")
@export_range(0.02, 1.0) var broadside_step: float = 0.11
@export_range(0.1, 5.0) var charge_windup: float = 1.0
@export_range(10.0, 3000.0) var charge_speed: float = 820.0
@export_range(0.1, 5.0) var charge_time: float = 0.75
@export_range(60.0, 1000.0) var coil_radius: float = 250.0
@export_range(0.5, 20.0) var coil_time: float = 4.5
