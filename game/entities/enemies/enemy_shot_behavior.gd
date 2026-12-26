class_name EnemyShotBehavior
extends RefCounted
## Changes how one enemy bullet flies. Set EnemyProjectile.behavior right after
## EnemyProjectilePool.fire(); the bullet forgets it when it leaves play.


## Before the bullet moves. It may change `velocity` or call expire().
func on_frame(_bullet: EnemyProjectile, _delta: float) -> void:
	pass


## Its lifetime ran out without hitting anything.
func on_end(_bullet: EnemyProjectile) -> void:
	pass
