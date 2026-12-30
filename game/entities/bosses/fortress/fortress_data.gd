class_name FortressData
extends BossData
## Fortaleza torreta: a fixed station with turrets around a shielded core.
## Its health is the core plus every turret (BossData.max_health is ignored).
## Thresholds 0.67 / 0.34 make each phase start right as half the turrets
## fall (phase 2) and as the core is exposed (phase 3).
## Attacks alternate: aimed fans from each turret, then a spinning spiral.
## With every turret destroyed the shield drops and the core fights alone.

@export_group("Station")
@export_range(10, 100000) var core_health: int = 6000
@export_range(10, 100000) var turret_health: int = 3000
@export_range(1, 8) var turret_count: int = 4
@export_range(8.0, 200.0) var core_radius: float = 46.0
@export_range(8.0, 100.0) var turret_radius: float = 26.0
## Distance from the core to each turret.
@export_range(20.0, 400.0) var turret_distance: float = 125.0
## Slow turn of the station between attacks (radians per second).
@export_range(0.0, 10.0) var spin_speed: float = 0.35
## Seconds between the end of one attack and the warning of the next.
@export_range(0.1, 10.0) var attack_pause: float = 1.3

@export_group("Fan")
## Seconds each turret shows its cone before firing.
@export_range(0.1, 5.0) var fan_windup: float = 0.9
@export_range(1, 32) var fan_count: int = 5
## Extra bullets per fan in each later phase.
@export_range(0, 8) var fan_count_per_phase: int = 1
@export_range(0.0, 360.0) var fan_spread_degrees: float = 50.0
## Fans fired per attack, one after another (aimed again each time).
@export_range(1, 8) var fan_volleys: int = 2

@export_group("Spiral")
## Seconds the warning ring glows before the spiral starts.
@export_range(0.1, 5.0) var spiral_windup: float = 1.0
@export_range(0.1, 20.0) var spiral_duration: float = 3.0
## Seconds between bullets of each spiral arm.
@export_range(0.02, 2.0) var spiral_fire_interval: float = 0.16
## Turn speed of the station while it spins (radians per second).
@export_range(0.0, 20.0) var spiral_spin_speed: float = 1.4

@export_group("Exposed core")
## Spiral arms the core fires itself once the turrets are gone.
@export_range(1, 16) var core_spiral_arms: int = 5
## Bullets in the core's fan.
@export_range(1, 32) var core_fan_count: int = 9


## The core and the turrets keep their share.
func with_health(total: int) -> BossData:
	var copy: FortressData = super(total) as FortressData
	var ratio: float = float(total) / float(core_health + turret_health * turret_count)
	copy.core_health = maxi(1, roundi(float(core_health) * ratio))
	copy.turret_health = maxi(1, roundi(float(turret_health) * ratio))
	return copy
