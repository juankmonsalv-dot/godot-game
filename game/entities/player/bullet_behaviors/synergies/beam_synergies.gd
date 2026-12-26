class_name BeamSynergies
extends RefCounted
## Turns on the big bullet synergies for the continuous laser (LaserBeam),
## which fires no bullets. Each time the beam burns an enemy it does what a
## bullet of the ship would do there: opens the well, the tornado or the storm
## on the enemy, or launches from the ship the saw or the planet that the
## synergy needs. The caps and pauses of BulletSynergies still apply.

## Physics frame of the last saw and the last planet of this beam.
var _last_saw: int = -100000
var _last_planet: int = -100000


## The beam of `ship`, pointing at `direction`, burned an enemy at `contact`.
func on_burn(ship: Player, contact: Vector2, direction: Vector2, stats: ProjectileStats) -> void:
	if stats.synergies.is_empty():
		return
	var parent: Node = ship.projectile_parent if ship.projectile_parent else ship.get_parent()
	if stats.synergies.has(&"supernova") or stats.synergies.has(&"pulsar"):
		BulletWell.open(parent, contact, stats)
	if stats.synergies.has(&"fire_tornado"):
		FireTornado.open(parent, contact, stats)
	if stats.synergies.has(&"storm"):
		StormBolt.open(ship, contact, stats)
	var rules: BulletSynergies = BulletSynergies.get_rules()
	if stats.synergies.has(&"saw") and BoomerangBehavior.get_saw_count() < rules.saw_max \
			and _is_ready(_last_saw, rules.beam_saw_pause):
		_last_saw = Engine.get_physics_frames()
		_launch(ship, parent, direction, stats, [&"boomerang"])
	if stats.synergies.has(&"planet_meteor") and OrbitBehavior.orbiting_count < rules.orbit_max_bullets \
			and _is_ready(_last_planet, rules.beam_planet_pause):
		_last_planet = Engine.get_physics_frames()
		_launch(ship, parent, direction, stats, [&"snowball", &"orbit"])


func _is_ready(last: int, pause: float) -> bool:
	return Engine.get_physics_frames() - last >= int(pause * Engine.physics_ticks_per_second)


## One bullet from the ship with only the behaviours in `kinds`, so it does
## its synergy and does not start the others a second time.
func _launch(ship: Player, parent: Node, direction: Vector2, source_stats: ProjectileStats, kinds: Array[StringName]) -> void:
	var stats: ProjectileStats = source_stats.copy()
	var kept: Array[BulletBehavior] = []
	for kind: StringName in kinds:
		kept.append(stats.find_behavior(kind))
	stats.behaviors = kept
	BulletSynergies.resolve(stats)
	var bullet: PlayerProjectile = PlayerProjectile.create()
	bullet.setup_with_stats(ship.global_position, direction, stats)
	bullet.shooter = ship
	parent.add_child(bullet)
