class_name OracleData
extends BossData
## Oráculo del Vacío: a priest behind crystal mirrors. Shots that hit a mirror
## come back at the ship, so the fight is about aiming between them. It jumps
## around a ritual circle, and from phase 2 it brings false copies (only the
## real one casts a shadow).

@export_group("Body")
@export_range(8.0, 200.0) var body_radius: float = 38.0
@export_range(0.1, 10.0) var attack_pause: float = 1.2

@export_group("Mirrors")
@export_range(10, 100000) var mirror_health: int = 750
@export_range(8.0, 100.0) var mirror_radius: float = 21.0
@export_range(40.0, 400.0) var mirror_distance: float = 112.0
## Degrees each guarding mirror sits away from the line to the ship.
@export_range(5.0, 90.0) var mirror_offset_degrees: float = 34.0
## How fast the guarding mirrors swing to face the ship (radians per second).
@export_range(0.1, 10.0) var mirror_turn_speed: float = 1.1
## Phase 3: mirrors in orbit and their speed (radians per second).
@export_range(0.0, 10.0) var orbit_speed: float = 1.1
## A mirror gives back at most one shot this often.
@export_range(0.02, 2.0) var reflect_interval: float = 0.16
@export_range(0.1, 3.0) var reflect_speed: float = 1.35

@export_group("Jump")
@export_range(50.0, 1000.0) var ritual_radius: float = 360.0
@export_range(1.0, 30.0) var jump_interval: float = 6.0
@export_range(0.1, 5.0) var jump_windup: float = 0.8

@export_group("Litany")
@export_range(0.1, 5.0) var litany_windup: float = 0.8
@export_range(1, 60) var litany_count: int = 15
@export_range(0.01, 1.0) var litany_interval: float = 0.065
@export_range(10.0, 360.0) var litany_spread_degrees: float = 130.0

@export_group("Clones")
@export_range(10, 100000) var clone_health: int = 360
@export_range(1, 60) var clone_litany_count: int = 6
