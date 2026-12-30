class_name SingularData
extends BossData
## Núcleo Singular: a singularity held by two broken rings. It never moves: it
## pulls the ship in. The rings stop every shot, so the core is only hit
## through their gaps. Phase 1 has one ring, phase 2 two that turn against each
## other, and in phase 3 both break and everything speeds up.

@export_group("Body")
@export_range(8.0, 200.0) var core_radius: float = 34.0
@export_range(0.1, 10.0) var attack_pause: float = 1.1

@export_group("Rings")
@export_range(40.0, 400.0) var outer_radius: float = 132.0
@export_range(30.0, 300.0) var inner_radius: float = 88.0
@export_range(4.0, 80.0) var ring_thickness: float = 24.0
## Gaps evenly spaced around each ring, and how wide they are.
@export_range(1, 8) var outer_gaps: int = 3
@export_range(1, 8) var inner_gaps: int = 4
@export_range(5.0, 120.0) var outer_gap_degrees: float = 56.0
@export_range(5.0, 120.0) var inner_gap_degrees: float = 46.0
## Radians per second. Before a spiral both line up a gap with the ship and
## then drift together: that is the moment to shoot.
@export_range(0.0, 10.0) var outer_speed: float = 0.7
@export_range(0.0, 10.0) var inner_speed: float = 1.0
@export_range(0.1, 20.0) var align_speed: float = 3.0
@export_range(0.0, 10.0) var aligned_drift: float = 0.22

@export_group("Gravity")
## Pull on the ship: strength / distance, up to the maximum (pixels per second).
@export_range(0.0, 200000.0) var pull_strength: float = 16000.0
@export_range(0.0, 400.0) var pull_max: float = 45.0

@export_group("Spiral")
@export_range(0.1, 5.0) var spiral_windup: float = 0.9
@export_range(0.5, 20.0) var spiral_time: float = 4.5
@export_range(1, 12) var spiral_arms: int = 4
@export_range(0.02, 1.0) var spiral_interval: float = 0.15
## Radians the arms turn per shot.
@export_range(0.0, 3.0) var spiral_step: float = 0.16

@export_group("Collapse and ejection")
@export_range(0.5, 10.0) var collapse_time: float = 2.0
@export_range(0.0, 400000.0) var collapse_strength: float = 60000.0
@export_range(0.0, 400.0) var collapse_max: float = 140.0
## The ejection hurts whoever was dragged this close.
@export_range(50.0, 600.0) var eject_radius: float = 210.0
@export_range(0, 6000) var eject_damage: int = 120
@export_range(4, 80) var eject_bullets: int = 26
## Seconds between the rings of an ejection (one per phase reached).
@export_range(0.1, 3.0) var eject_interval: float = 0.4
