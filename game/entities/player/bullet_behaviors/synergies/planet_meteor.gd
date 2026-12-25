class_name PlanetMeteor
extends SynergyArea
## Synergy "planet_meteor" (Bola de nieve + Anillo orbital): orbiting bullets
## are planets, and at the end of their orbit they fall on an enemy as meteors.

const ROCK: Color = Color(0.35, 0.95, 0.45)
const RING: Color = Color(1.0, 0.55, 0.85)
const TAIL_POINTS: int = 10
const RADIUS: float = 17.0

var _direction: Vector2 = Vector2.RIGHT
var _prey: Node2D


static func open(bullet: PlayerProjectile) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var prey: Node2D = nearest(bullet, bullet.global_position, rules.meteor_range)
	if prey == null:
		return
	var meteor := PlanetMeteor.new()
	meteor.lifetime = rules.meteor_range / rules.meteor_speed * 1.3
	meteor._prey = prey
	meteor._direction = bullet.global_position.direction_to(prey.global_position)
	launch(meteor, &"planet_meteor", bullet.get_parent(), bullet.global_position, bullet.get_stats(), rules.meteor_max, 0.0)


func _step(delta: float) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	# Pooled enemies are hidden when they die: then it just flies on.
	if is_instance_valid(_prey) and _prey.is_visible_in_tree():
		_direction = global_position.direction_to(_prey.global_position)
	var step: Vector2 = _direction * rules.meteor_speed * delta
	var touched: Array[Node2D] = BulletArea.on_segment(self, global_position, global_position + step, RADIUS * 2.0, 1)
	global_position += step
	if not touched.is_empty():
		global_position = touched[0].global_position
		lifetime = age


func _finish() -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var radius: float = rules.meteor_radius * stats.blast_radius_multiplier
	_hurt(BulletArea.in_circle(self, global_position, radius), rules.meteor_damage_ratio, 1.0)
	NeonFx.explosion(global_position, ROCK, radius * 0.45)
	NeonFx.ring(global_position, RING, radius)
	NeonFx.shake(0.18)
	Sfx.play_at(&"meteor_crack", global_position)


func _draw() -> void:
	for i: int in range(TAIL_POINTS, 0, -1):
		var t: float = float(i) / TAIL_POINTS
		draw_circle(-_direction * 95.0 * t, RADIUS * (1.1 - t), Color(RING.lerp(ROCK, t), 0.5 * (1.0 - t) + 0.08))
	draw_planet(self, RADIUS)


## A striped ball with a tilted ring; also drawn on orbiting bullets.
static func draw_planet(canvas: CanvasItem, radius: float) -> void:
	canvas.draw_circle(Vector2.ZERO, radius * 1.35, Color(ROCK, 0.18))
	canvas.draw_circle(Vector2.ZERO, radius, ROCK.darkened(0.35))
	canvas.draw_circle(Vector2(-0.22, -0.22) * radius, radius * 0.7, ROCK)
	canvas.draw_circle(Vector2(-0.35, -0.35) * radius, radius * 0.28, ROCK.lightened(0.6))
	var ring := PackedVector2Array()
	for i: int in 25:
		ring.append((Vector2.from_angle(TAU * i / 24.0) * Vector2(1.75, 0.45) * radius).rotated(-0.4))
	canvas.draw_polyline(ring, RING, radius * 0.17)
