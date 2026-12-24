class_name SnowballBehavior
extends BulletBehavior
## "Bola de nieve": the bullet grows and hits harder the longer it flies.
## Synergies: snowball_mine (a grown bullet leaves a mine with a wider blast),
## supernova (see BulletWell) and planet_meteor (see OrbitBehavior). A saw
## (BoomerangBehavior) is already as big as it gets and does not grow.
## Numbers in BulletSynergies (Snowball group).

const COLOR: Color = Color(0.8, 0.95, 1.0)
## Ball radius when fully grown, before the bullet's own scale.
const DRAW_RADIUS: float = 4.5


func get_kind() -> StringName:
	return &"snowball"


func on_fired(bullet: PlayerProjectile) -> void:
	bullet.memo[&"snow_size"] = bullet.get_stats().size
	bullet.memo[&"snow_damage"] = bullet.get_stats().damage


func on_frame(bullet: PlayerProjectile, _delta: float) -> void:
	var growth: float = get_growth(bullet)
	if bullet.parked or bullet.memo.has(&"saw_base_size") or bullet.memo.get(&"snow_growth", -1.0) == growth:
		return
	bullet.memo[&"snow_growth"] = growth
	var rules: BulletSynergies = BulletSynergies.get_rules()
	bullet.set_size(bullet.memo[&"snow_size"] * lerpf(1.0, rules.snowball_max_size, growth))
	bullet.get_stats().damage = bullet.memo[&"snow_damage"] * lerpf(1.0, rules.snowball_max_damage, growth)
	bullet.queue_redraw()
	# The bolt melts into the ball as it grows.
	var body: CanvasItem = bullet.get_node_or_null(^"Body") as CanvasItem
	if body != null:
		body.self_modulate.a = 1.0 - growth
		body.visible = growth < 0.4


func draw(bullet: PlayerProjectile) -> void:
	var growth: float = bullet.memo.get(&"snow_growth", 0.0)
	if bullet.parked or growth <= 0.05 or OrbitBehavior.is_planet(bullet):
		return
	var radius: float = DRAW_RADIUS * growth
	bullet.draw_circle(Vector2.ZERO, radius * 1.7, Color(COLOR, 0.2))
	bullet.draw_circle(Vector2.ZERO, radius, Color(COLOR, 0.85))
	# Ice facets that roll with the ball.
	for i: int in 3:
		var angle: float = bullet.age * 9.0 + TAU * i / 3.0
		bullet.draw_line(Vector2.ZERO, Vector2.from_angle(angle) * radius, Color(0.35, 0.65, 1.0, 0.8), 0.8)


## 0 when fired, 1 when fully grown.
static func get_growth(bullet: PlayerProjectile) -> float:
	if bullet.parked:
		return bullet.memo.get(&"snow_growth", 0.0)
	return clampf(bullet.age / BulletSynergies.get_rules().snowball_grow_time, 0.0, 1.0)
