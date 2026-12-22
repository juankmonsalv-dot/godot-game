class_name LaserWebBehavior
extends BulletBehavior
## "Red láser": beams join your bullets in the order they were fired and burn
## what crosses them. Each bullet only reports where it is; LaserWeb draws the
## beams and does the damage.
## Synergy: web_orbit (orbiting bullets close the web into a ring).
## Numbers in BulletSynergies (Laser web group).


func get_kind() -> StringName:
	return &"laser_web"


func on_fired(bullet: PlayerProjectile) -> void:
	LaserWeb.ensure(bullet.get_parent())


func on_frame(bullet: PlayerProjectile, _delta: float) -> void:
	LaserWeb.report(bullet)
