class_name EchoBossData
extends BossData
## El Eco: a ship that won an earlier run, with the items it had. It shoots the
## way that build shot, within the limits below, and uses its ship's ability.
## Make one with EchoVault.make_boss(); without `build` it copies the ship it fights.

## What it fights with. Null = the target's current build.
@export var build: EchoBuild
@export var look: EchoSkin.Look = EchoSkin.Look.HOLOGRAM

@export_group("Strength")
## max_health times this, from the weakest build to the most broken one.
@export var health_range: Vector2 = Vector2(0.9, 1.8)
## Longest and shortest pause between bursts, from the weakest build to the strongest.
@export var pause_range: Vector2 = Vector2(1.5, 0.8)

@export_group("Flight")
@export_range(8.0, 200.0) var body_radius: float = 26.0
@export_range(8.0, 200.0) var skin_radius: float = 34.0
@export_range(10.0, 2000.0) var speed: float = 250.0
## Distance it likes to keep from the ship.
@export_range(0.0, 1000.0) var distance: float = 330.0

@export_group("Weapon limits")
@export_range(0.1, 5.0) var burst_windup: float = 0.65
@export_range(0.1, 10.0) var burst_time: float = 1.6
## Part of the build's fire rate it reaches, and the most volleys per second.
@export_range(0.05, 1.0) var fire_rate_ratio: float = 0.5
@export_range(0.5, 20.0) var max_fire_rate: float = 4.5
@export_range(1, 40) var max_bullets: int = 9
## Bullets per second while it shoots, whatever the build.
@export_range(1.0, 200.0) var max_bullets_per_second: float = 24.0
## Hull a bullet, beam or blast takes at most, and the damage per shot that reaches it.
@export_range(60, 600) var max_damage: int = 120
@export var heavy_damage: float = 240.0

@export_group("Beams")
@export_range(0.1, 5.0) var beam_windup: float = 0.8
@export_range(0.05, 5.0) var beam_time: float = 0.35
@export_range(1, 20) var max_beams: int = 5
@export_range(4.0, 200.0) var beam_width: float = 26.0
@export_range(100.0, 4000.0) var beam_length: float = 1500.0

@export_group("Shield")
## Each shield point of the build (up to max_shield_points) blocks this part of its health.
@export_range(0.0, 0.2) var shield_ratio: float = 0.02
@export_range(0, 10) var max_shield_points: int = 4

@export_group("Ability")
@export_range(1.0, 60.0) var ability_interval: float = 8.0
@export_range(0.2, 5.0) var ability_windup: float = 0.9
@export_range(10.0, 1000.0) var blast_radius: float = 230.0
@export_range(100.0, 3000.0) var dash_speed: float = 950.0


func get_health_for(from: EchoBuild) -> int:
	var toughness: float = clampf(sqrt(float(from.hull + from.shield) / (5.0 * Balance.HULL_UNIT)), 0.85, 1.25)
	return roundi(float(max_health) * lerpf(health_range.x, health_range.y, from.get_strength()) * toughness)


## Hull one of its hits takes.
func get_hit_damage(from: EchoBuild) -> int:
	return mini(max_damage, projectile_damage + (Balance.HULL_UNIT if from.damage >= heavy_damage else 0))
