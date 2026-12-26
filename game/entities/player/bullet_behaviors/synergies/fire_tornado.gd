class_name FireTornado
extends SynergyArea
## Synergy "fire_tornado" (Cañón helicoidal + Estela de fuego): the hit of a
## burning helix raises a fire tornado that walks from enemy to enemy.

const OUTER: Color = Color(1.0, 0.28, 0.05)
const INNER: Color = Color(1.0, 0.78, 0.25)
const RINGS: int = 11
const SIGHT: float = 520.0


static func open(parent: Node, at: Vector2, source_stats: ProjectileStats) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var tornado := FireTornado.new()
	tornado.lifetime = rules.tornado_lifetime
	if launch(tornado, &"fire_tornado", parent, at, source_stats, rules.tornado_max, rules.tornado_pause):
		Sfx.play_at(&"fire_burn", at)


func _step(delta: float) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var prey: Node2D = nearest(self, global_position, SIGHT)
	if prey != null:
		global_position = global_position.move_toward(prey.global_position, rules.tornado_speed * delta)
	_hurt(BulletArea.in_circle(self, global_position, rules.tornado_radius), rules.tornado_damage_ratio, rules.tornado_tick)


func _draw() -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var alpha: float = minf(1.0, minf(age * 6.0, (lifetime - age) * 4.0))
	var height: float = rules.tornado_radius * 2.3 * alpha
	draw_circle(Vector2.ZERO, rules.tornado_radius, Color(OUTER, 0.12 * alpha))
	# A funnel: rings that get wider and sway more toward the top.
	for i: int in RINGS:
		var t: float = float(i) / (RINGS - 1)
		var center := Vector2(sin(age * 7.0 + t * 4.0) * 12.0 * t, rules.tornado_radius * 0.35 - height * t)
		var width: float = lerpf(8.0, rules.tornado_radius * 0.95, pow(t, 1.3))
		draw_set_transform(center, 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, width, Color(OUTER, 0.2 * alpha))
		var spin: float = age * 16.0 + t * 5.0
		draw_arc(Vector2.ZERO, width, spin, spin + 3.6, 20, Color(OUTER.lerp(INNER, 1.0 - t), 0.95 * alpha), 7.0)
		draw_arc(Vector2.ZERO, width * 0.65, spin + 2.0, spin + 4.4, 14, Color(INNER, 0.9 * alpha), 4.0)
	draw_set_transform(Vector2.ZERO)
