class_name HelixBehavior
extends BulletBehavior
## "Cañón helicoidal": the bullet weaves around its straight path; consecutive
## bullets weave to opposite sides, so a pair draws a double helix.
## Synergy: helix_orbit (orbiting bullets weave in and out, see OrbitBehavior).
## Numbers in BulletSynergies (Helix group).

const COLOR: Color = Color(0.45, 1.0, 0.75)

static var _next_side: float = 1.0


func get_kind() -> StringName:
	return &"helix"


func get_role() -> Role:
	return Role.MOTION


func on_fired(bullet: PlayerProjectile) -> void:
	bullet.memo[&"helix_side"] = _next_side
	_next_side = -_next_side
	bullet.modulate = bullet.modulate * COLOR.lightened(0.35)


func get_motion(bullet: PlayerProjectile, delta: float) -> Vector2:
	var side: Vector2 = bullet.velocity.normalized().orthogonal() * float(bullet.memo[&"helix_side"])
	return bullet.velocity * delta + side * (offset_at(bullet.age) - offset_at(bullet.age - delta))


## Sideways distance from the straight path, `age` seconds after the shot.
static func offset_at(age: float) -> float:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	return sin(maxf(0.0, age) * TAU * rules.helix_turns_per_second) * rules.helix_width
