class_name BulletBehavior
extends Resource
## One way a player bullet can behave differently: orbit the ship, come back
## like a boomerang, turn into a mine, erase enemy bullets...
## Items add behaviours through ProjectileModifier.behaviors.
##
## Behaviours are shared and stateless: what one bullet remembers lives on the
## bullet (age, phase, memo). Their numbers live in BulletSynergies (one
## balance file for all of them), and how two of them combine is decided in
## BulletSynergies too, never here: a behaviour only asks
## `bullet.has_synergy(&"id")`.
##
## Hooks, in the order a bullet meets them:
##   on_fired → get_motion (motion owner only) / on_frame → on_hit / on_wall
##   → on_expire → on_removed

enum Role {
	## Adds something on top of any movement (lead shield, mine).
	EXTRA,
	## Owns the movement: only one per bullet (BulletSynergies picks it).
	MOTION,
}


## Unique name used by the synergy table (orbit, boomerang...).
func get_kind() -> StringName:
	return &""


func get_role() -> Role:
	return Role.EXTRA


## Once, when the bullet enters the tree.
func on_fired(_bullet: PlayerProjectile) -> void:
	pass


## Motion owners only: how far the bullet moves this frame. They may also
## update bullet.velocity (it sets the bullet's facing and wall bounces).
func get_motion(bullet: PlayerProjectile, delta: float) -> Vector2:
	return bullet.velocity * delta


## Every frame, after the bullet moved (every behaviour, motion owner too).
func on_frame(_bullet: PlayerProjectile, _delta: float) -> void:
	pass


## After the bullet hit an enemy (damage already done).
func on_hit(_bullet: PlayerProjectile, _collider: Object, _contact: Vector2) -> void:
	pass


## The bullet touched a wall it cannot bounce off. Return true to keep it
## alive (the behaviour took it over).
func on_wall(_bullet: PlayerProjectile, _contact: Vector2) -> bool:
	return false


## The bullet ran out of lifetime. Return true to keep it alive.
func on_expire(_bullet: PlayerProjectile) -> bool:
	return false


## Extra drawing on the bullet (its _draw). Call bullet.queue_redraw() from
## another hook to have it run again (a mine's pulsing ring).
func draw(_bullet: PlayerProjectile) -> void:
	pass


## The bullet is leaving the tree for any reason (release counters here).
func on_removed(_bullet: PlayerProjectile) -> void:
	pass
