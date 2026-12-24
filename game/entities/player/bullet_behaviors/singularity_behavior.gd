class_name SingularityBehavior
extends BulletBehavior
## "Núcleo de singularidad": where the bullet first hits, or runs out of
## range, a small gravity well opens and drags enemies together (BulletWell).
## Synergies: singularity_mine (the mine's blast opens the well instead),
## supernova (the well blows up when it closes) and pulsar (spinning beams).
## Numbers in BulletSynergies (Singularity group).


func get_kind() -> StringName:
	return &"singularity"


func on_hit(bullet: PlayerProjectile, _collider: Object, contact: Vector2) -> void:
	_open_once(bullet, contact)


func on_expire(bullet: PlayerProjectile) -> bool:
	if not bullet.has_synergy(&"singularity_mine"):
		_open_once(bullet, bullet.global_position)
	return false


func _open_once(bullet: PlayerProjectile, at: Vector2) -> void:
	if bullet.memo.has(&"well_open"):
		return
	bullet.memo[&"well_open"] = true
	BulletWell.open(bullet.get_parent(), at, bullet.get_stats())
