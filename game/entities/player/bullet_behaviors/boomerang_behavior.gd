class_name BoomerangBehavior
extends BulletBehavior
## "Bumerán": the bullet slows down on the way out, turns around and flies back
## to the ship, hitting again what it already hit. The ship catches it.
## Synergies: boomerang_orbit (caught bullets start orbiting),
## boomerang_mine (drops a mine where it turns) and saw (a giant blade that
## cuts through everything).
## Numbers in BulletSynergies (Boomerang group).

const PHASE_OUT: int = 0
const PHASE_BACK: int = 1
const SAW_COLOR: Color = Color(1.0, 0.16, 0.24)
const SAW_STEEL: Color = Color(0.86, 0.9, 1.0)
const SAW_TEETH: int = 10

## Saws flying right now (shared by every ship).
static var _saw_count: int = 0


func get_kind() -> StringName:
	return &"boomerang"


func get_role() -> Role:
	return Role.MOTION


func on_fired(bullet: PlayerProjectile) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	bullet.memo[&"boomerang_turn_at"] = bullet.get_stats().lifetime * rules.boomerang_turn_ratio
	if bullet.has_synergy(&"saw") and _saw_count < rules.saw_max:
		_become_saw(bullet, rules)


func on_frame(bullet: PlayerProjectile, _delta: float) -> void:
	if not is_saw(bullet):
		return
	bullet.queue_redraw()
	if bullet.age >= bullet.memo[&"saw_rehit_at"]:
		bullet.memo[&"saw_rehit_at"] = bullet.age + BulletSynergies.get_rules().saw_rehit_time
		bullet.clear_hits()


func on_removed(bullet: PlayerProjectile) -> void:
	if is_saw(bullet):
		_saw_count -= 1


func draw(bullet: PlayerProjectile) -> void:
	if not is_saw(bullet) or bullet.parked:
		return
	# The bullet is scaled by its size: draw in world pixels.
	var unit: float = 1.0 / maxf(bullet.scale.x, 0.01)
	var radius: float = BulletSynergies.get_rules().saw_radius * unit
	var spin: float = bullet.age * 26.0
	var blade := PackedVector2Array()
	for i: int in SAW_TEETH:
		var angle: float = spin + TAU * i / SAW_TEETH
		blade.append(Vector2.from_angle(angle) * radius * 0.74)
		blade.append(Vector2.from_angle(angle + 0.42) * radius * 1.12)
	bullet.draw_circle(Vector2.ZERO, radius * 1.3, Color(SAW_COLOR, 0.2))
	bullet.draw_colored_polygon(blade, SAW_COLOR)
	bullet.draw_circle(Vector2.ZERO, radius * 0.68, SAW_STEEL.darkened(0.45))
	bullet.draw_arc(Vector2.ZERO, radius * 0.68, 0.0, TAU, 28, SAW_STEEL, 2.5 * unit)
	for i: int in 3:
		var hole: Vector2 = Vector2.from_angle(spin + TAU * i / 3.0) * radius * 0.4
		bullet.draw_circle(hole, radius * 0.13, Color(0.05, 0.02, 0.06))
	bullet.draw_circle(Vector2.ZERO, radius * 0.17, SAW_COLOR.lightened(0.5))


static func is_saw(bullet: PlayerProjectile) -> bool:
	return bullet.memo.has(&"saw_base_size")


static func get_saw_count() -> int:
	return _saw_count


func _become_saw(bullet: PlayerProjectile, rules: BulletSynergies) -> void:
	_saw_count += 1
	bullet.memo[&"saw_base_size"] = bullet.get_stats().size
	bullet.get_stats().damage *= rules.saw_damage_ratio
	bullet.memo[&"saw_rehit_at"] = rules.saw_rehit_time
	bullet.set_size(rules.saw_radius / ProjectileStats.BASE_RADIUS)
	bullet.cut_through()
	(bullet.get_node(^"Body") as CanvasItem).visible = false


func get_motion(bullet: PlayerProjectile, delta: float) -> Vector2:
	var ship: Node2D = bullet.shooter
	if not is_instance_valid(ship):
		return bullet.velocity * delta
	var rules: BulletSynergies = BulletSynergies.get_rules()
	if bullet.phase == PHASE_OUT:
		var turn_at: float = bullet.memo[&"boomerang_turn_at"]
		if bullet.age < turn_at:
			var slow: float = lerpf(1.0, rules.boomerang_min_speed_ratio, bullet.age / turn_at)
			return bullet.velocity * (delta * slow)
		_turn(bullet, rules)
	var to_ship: Vector2 = ship.global_position - bullet.global_position
	if to_ship.length() <= rules.boomerang_catch_radius:
		_catch(bullet)
		return bullet.velocity * delta if not bullet.is_retired() else Vector2.ZERO
	var speed: float = bullet.get_stats().speed * rules.boomerang_return_speed_ratio
	var rate: float = deg_to_rad(rules.boomerang_return_turn_degrees) * delta
	var turn: float = clampf(angle_difference(bullet.velocity.angle(), to_ship.angle()), -rate, rate)
	bullet.velocity = Vector2.from_angle(bullet.velocity.angle() + turn) * speed
	return bullet.velocity * delta


func _turn(bullet: PlayerProjectile, rules: BulletSynergies) -> void:
	bullet.phase = PHASE_BACK
	bullet.clear_hits()
	bullet.set_lifetime(rules.boomerang_return_lifetime)
	if bullet.has_synergy(&"boomerang_mine"):
		MineBehavior.drop_mine(bullet)
	if is_saw(bullet):
		bullet.spawn_fragments(bullet.global_position, bullet.get_stats().fragments * rules.saw_shards_per_point, 360.0)


func _catch(bullet: PlayerProjectile) -> void:
	var orbit: BulletBehavior = bullet.find_behavior(&"orbit")
	if orbit != null and bullet.has_synergy(&"boomerang_orbit"):
		# Fly on through the ship and out to the orbit.
		bullet.phase = 0
		bullet.clear_hits()
		bullet.set_motion(orbit)
		return
	bullet.retire()
