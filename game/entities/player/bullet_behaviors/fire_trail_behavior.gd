class_name FireTrailBehavior
extends BulletBehavior
## "Estela de fuego": the bullet leaves embers behind that keep burning the
## enemies that cross them (FireTrail holds and draws them).
## Synergies: mine_fire (the blast of a mine leaves a ring of fire) and
## fire_tornado (hits of a burning helix raise a tornado).
## Numbers in BulletSynergies (Fire trail group).

const MAX_GAP: float = 150.0


func get_kind() -> StringName:
	return &"fire_trail"


func on_fired(bullet: PlayerProjectile) -> void:
	bullet.memo[&"fire_from"] = bullet.global_position
	FireTrail.ensure(bullet.get_parent())


func on_hit(bullet: PlayerProjectile, _collider: Object, contact: Vector2) -> void:
	if bullet.has_synergy(&"fire_tornado"):
		FireTornado.open(bullet.get_parent(), contact, bullet.get_stats())


func on_frame(bullet: PlayerProjectile, _delta: float) -> void:
	if bullet.parked:
		return
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var last: Vector2 = bullet.memo[&"fire_from"]
	var here: Vector2 = bullet.global_position
	if last.distance_squared_to(here) > MAX_GAP * MAX_GAP:
		# It jumped (wall portal): no fire across the arena.
		last = here
	var damage: float = bullet.get_stats().damage * rules.fire_damage_ratio
	while last.distance_to(here) >= rules.fire_spacing:
		last = last.move_toward(here, rules.fire_spacing)
		FireTrail.add_ember(last, damage)
	bullet.memo[&"fire_from"] = last
