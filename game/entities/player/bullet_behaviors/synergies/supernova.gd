class_name Supernova
extends SynergyArea
## Synergy "supernova" (Bola de nieve + Núcleo de singularidad): when the well
## closes, everything it gathered blows up. One hit; the rest is only light.

const HOT: Color = Color(1.0, 0.8, 0.35)
const COLD: Color = Color(0.35, 0.65, 1.0)
const RAYS: int = 14

var _radius: float = 0.0


static func open(parent: Node, at: Vector2, source_stats: ProjectileStats) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var nova := Supernova.new()
	nova.lifetime = 0.55
	nova._radius = rules.nova_radius * source_stats.blast_radius_multiplier
	launch(nova, &"supernova", parent, at, source_stats, rules.well_max, 0.0)


func _ready() -> void:
	_hurt(BulletArea.in_circle(self, global_position, _radius), BulletSynergies.get_rules().nova_damage_ratio, lifetime)
	NeonFx.explosion(global_position, HOT, _radius * 0.4)
	NeonFx.shake(0.3)
	Sfx.play_at(&"shockwave", global_position)


func _draw() -> void:
	var life: float = get_life()
	var grow: float = 1.0 - pow(1.0 - life, 3.0)
	var fade: float = 1.0 - life
	draw_circle(Vector2.ZERO, _radius * grow, Color(COLD, 0.16 * fade))
	for i: int in RAYS:
		var direction: Vector2 = Vector2.from_angle(TAU * i / RAYS + 0.2)
		var reach: float = _radius * grow * (1.15 if i % 2 == 0 else 0.75)
		var side: Vector2 = direction.orthogonal() * 7.0 * fade
		draw_colored_polygon(PackedVector2Array([side, direction * maxf(reach, 1.0), -side + direction * 0.5]), Color(HOT, 0.75 * fade))
	draw_arc(Vector2.ZERO, _radius * grow, 0.0, TAU, 56, Color(COLD.lightened(0.3), fade), 7.0 * fade + 1.0)
	draw_arc(Vector2.ZERO, _radius * grow * 0.72, 0.0, TAU, 48, Color(HOT, 0.8 * fade), 4.0 * fade + 1.0)
	draw_circle(Vector2.ZERO, _radius * 0.32 * fade, Color(1.0, 0.97, 0.88, fade))
