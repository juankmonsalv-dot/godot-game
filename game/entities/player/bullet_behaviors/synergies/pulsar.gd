class_name Pulsar
extends SynergyArea
## Synergy "pulsar" (Red láser + Núcleo de singularidad): a small star opens
## with the well and sweeps the arena with spinning beams.

const COLOR: Color = Color(0.2, 1.0, 0.95)
const CORE: Color = Color(0.92, 1.0, 1.0)


static func open(parent: Node, at: Vector2, source_stats: ProjectileStats) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var star := Pulsar.new()
	star.lifetime = rules.pulsar_lifetime
	launch(star, &"pulsar", parent, at, source_stats, rules.pulsar_max, 0.0)


func _step(_delta: float) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var reach: float = rules.pulsar_length * _get_open()
	if reach < 10.0:
		return
	for i: int in rules.pulsar_beams:
		var tip: Vector2 = global_position + _get_direction(i, rules) * reach
		var hit: Array[Node2D] = BulletArea.on_segment(self, global_position, tip, rules.pulsar_width)
		if not hit.is_empty():
			_hurt(hit, rules.pulsar_damage_ratio, rules.pulsar_tick)
			Sfx.play_at(&"web_burn", hit[0].global_position)


func _get_direction(beam: int, rules: BulletSynergies) -> Vector2:
	return Vector2.from_angle(TAU * beam / rules.pulsar_beams + age * deg_to_rad(rules.pulsar_spin_degrees))


## Beams shoot out at the start and shrink at the end (0-1).
func _get_open() -> float:
	return minf(1.0, minf(age * 7.0, (lifetime - age) * 5.0))


func _draw() -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var open_ratio: float = _get_open()
	for i: int in rules.pulsar_beams:
		var direction: Vector2 = _get_direction(i, rules)
		var tip: Vector2 = direction * rules.pulsar_length * open_ratio
		var side: Vector2 = direction.orthogonal() * rules.pulsar_width
		# A cone of light with a white thread inside.
		if open_ratio > 0.05:
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tip + side, tip - side]), Color(COLOR, 0.25))
		draw_line(Vector2.ZERO, tip, Color(COLOR, 0.85), 6.0)
		draw_line(Vector2.ZERO, tip, CORE, 2.0)
	var beat: float = 1.0 + 0.2 * sin(age * 30.0)
	draw_circle(Vector2.ZERO, 24.0 * beat * open_ratio, Color(COLOR, 0.3))
	draw_circle(Vector2.ZERO, 12.0 * beat * open_ratio, CORE)
