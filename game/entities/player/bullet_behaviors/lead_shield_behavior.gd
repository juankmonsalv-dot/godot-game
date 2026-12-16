class_name LeadShieldBehavior
extends BulletBehavior
## "Escudo de plomo": the bullet erases the enemy bullets it touches and keeps
## flying. Each bullet only reports where it is; LeadShieldSweeper checks
## every enemy bullet once per frame against all of them.
## Synergies: orbit_shield (orbiting bullets reach much further) and
## mine_shield (see MineBehavior). Numbers in BulletSynergies.


func get_kind() -> StringName:
	return &"lead_shield"


func on_fired(bullet: PlayerProjectile) -> void:
	LeadShieldSweeper.ensure(bullet.get_parent())


func on_frame(bullet: PlayerProjectile, _delta: float) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var radius: float = bullet.get_hit_radius() + rules.shield_extra_radius
	if bullet.has_synergy(&"orbit_shield") and OrbitBehavior.is_orbiting(bullet):
		radius = maxf(radius, rules.orbit_shield_radius)
	LeadShieldSweeper.report(bullet.global_position, radius)
