class_name StormBolt
extends SynergyArea
## Synergy "storm" (Mitosis + Cadena eléctrica): when a bullet divides,
## or hits before that, lightning falls from above on the enemies near it.

const COLOR: Color = Color(0.72, 0.4, 1.0)
const CORE: Color = Color(1.0, 0.95, 0.6)
const HEIGHT: float = 420.0
const STEPS: int = 9

## One polyline per bolt, in global coordinates.
var _bolts: Array[PackedVector2Array] = []


## Strikes up to storm_bolts enemies around `at`.
static func open(from: Node2D, at: Vector2, source_stats: ProjectileStats) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var targets: Array[Node2D] = BulletArea.in_circle(from, at, rules.storm_range)
	if targets.is_empty():
		return
	targets.shuffle()
	targets.resize(mini(targets.size(), rules.storm_bolts))
	var storm := StormBolt.new()
	storm.lifetime = 0.28
	for target: Node2D in targets:
		storm._bolts.append(_make_bolt(target.global_position))
	if launch(storm, &"storm", from.get_parent(), Vector2.ZERO, source_stats, rules.storm_max, rules.storm_pause):
		Sfx.play_at(&"laser_hit", at)


static func _make_bolt(ground: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in STEPS + 1:
		var t: float = float(i) / STEPS
		var sway: float = 0.0 if i == STEPS else randf_range(-26.0, 26.0)
		points.append(ground + Vector2(sway + 60.0 * (1.0 - t), -HEIGHT * (1.0 - t)))
	return points


func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	var rules: BulletSynergies = BulletSynergies.get_rules()
	for bolt: PackedVector2Array in _bolts:
		var ground: Vector2 = bolt[-1]
		_hurt(BulletArea.in_circle(self, ground, rules.storm_radius), rules.storm_damage_ratio, lifetime)
		NeonFx.explosion(ground, COLOR, 22.0)
	NeonFx.shake(0.1)


func _draw() -> void:
	var fade: float = 1.0 - get_life()
	var rules: BulletSynergies = BulletSynergies.get_rules()
	for bolt: PackedVector2Array in _bolts:
		var ground: Vector2 = bolt[-1]
		draw_polyline(bolt, Color(COLOR, 0.35 * fade), 20.0)
		draw_polyline(bolt, Color(COLOR, 0.9 * fade), 9.0)
		draw_polyline(bolt, Color(CORE, fade), 3.5)
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, rules.storm_radius, Color(COLOR, 0.35 * fade))
		draw_arc(Vector2.ZERO, rules.storm_radius * (0.5 + 0.5 * get_life()), 0.0, TAU, 28, Color(CORE, fade), 3.0)
		draw_set_transform(Vector2.ZERO)
