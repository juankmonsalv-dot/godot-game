class_name MineBehavior
extends BulletBehavior
## "Minador": when a bullet runs out of range (or hits a wall it cannot bounce
## off) it stays there as a mine. An enemy close by, or the end of
## mine_lifetime, sets it off: a blast that hurts every enemy around.
## Synergies: orbit_mine, boomerang_mine, mine_shield, mine_fragments,
## mine_chain. Numbers in BulletSynergies (Mine group).

const ENEMY_MASK: int = 1 << 1
const MAX_BLAST_TARGETS: int = 24
## Seconds between two looks for enemies near a mine.
const SCAN_INTERVAL: float = 0.1
const COLOR: Color = Color(1.0, 0.45, 0.25)

## Mines in play, oldest first (shared by every ship).
static var _mines: Array[PlayerProjectile] = []
static var _query: PhysicsShapeQueryParameters2D


func get_kind() -> StringName:
	return &"mine"


func on_fired(bullet: PlayerProjectile) -> void:
	if bullet.memo.has(&"mine_drop"):
		_arm(bullet)


func on_expire(bullet: PlayerProjectile) -> bool:
	if bullet.parked:
		_explode(bullet)
		return true
	if OrbitBehavior.is_orbiting(bullet) and not bullet.has_synergy(&"orbit_mine"):
		return false
	_arm(bullet)
	return true


func on_wall(bullet: PlayerProjectile, _contact: Vector2) -> bool:
	if bullet.parked:
		return false
	_arm(bullet)
	return true


func on_frame(bullet: PlayerProjectile, _delta: float) -> void:
	if not bullet.parked:
		return
	bullet.queue_redraw()
	if bullet.age < bullet.memo[&"mine_scan_at"]:
		return
	bullet.memo[&"mine_scan_at"] = bullet.age + SCAN_INTERVAL
	var rules: BulletSynergies = BulletSynergies.get_rules()
	if not _enemies_near(bullet, rules.mine_trigger_radius, 1).is_empty():
		_explode(bullet)


func on_removed(bullet: PlayerProjectile) -> void:
	_mines.erase(bullet)


func draw(bullet: PlayerProjectile) -> void:
	if not bullet.parked:
		return
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var armed: bool = bullet.age >= bullet.memo[&"mine_armed_at"]
	var pulse: float = 0.5 + 0.5 * sin(bullet.age * (12.0 if armed else 4.0))
	# The bullet is scaled by its size: draw in world pixels.
	var unit: float = 1.0 / maxf(bullet.scale.x, 0.01)
	var color := Color(COLOR, 0.25 + 0.35 * pulse)
	bullet.draw_arc(Vector2.ZERO, rules.mine_trigger_radius * unit, 0.0, TAU, 32, color, 1.5 * unit)
	PropSprites.get_art("item_props", &"mine").draw_at(bullet, Vector2.ZERO, 0.0, Color.WHITE, Vector2.ONE * unit)
	bullet.draw_circle(Vector2.ZERO, (2.0 + 2.5 * pulse) * unit, Color(COLOR.lightened(0.3), 0.4 + 0.5 * pulse))


## Drops a mine where `source` is (boomerang_mine). It copies the bullet but
## keeps only the mine behaviour.
static func drop_mine(source: PlayerProjectile) -> void:
	var stats: ProjectileStats = source.get_stats().copy()
	var mine: BulletBehavior = stats.find_behavior(&"mine")
	if mine == null:
		return
	var only_mine: Array[BulletBehavior] = [mine]
	stats.behaviors = only_mine
	stats.motion = null
	var bullet: PlayerProjectile = PlayerProjectile.create()
	bullet.setup_with_stats(source.global_position, source.velocity, stats)
	bullet.shooter = source.shooter
	bullet.memo[&"mine_drop"] = true
	source.get_parent().add_child.call_deferred(bullet)


## Mines in play right now.
static func get_mine_count() -> int:
	return _mines.size()


func _arm(bullet: PlayerProjectile) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	bullet.park()
	bullet.rotation = 0.0
	# The pulsing mine is drawn in draw(); the bolt sprite would cover it.
	var body: CanvasItem = bullet.get_node_or_null(^"Body") as CanvasItem
	if body != null:
		body.visible = false
	bullet.set_lifetime(rules.mine_lifetime)
	bullet.memo[&"mine_armed_at"] = bullet.age + rules.mine_arm_time
	bullet.memo[&"mine_scan_at"] = bullet.age + rules.mine_arm_time
	_mines.append(bullet)
	while _mines.size() > rules.mine_max:
		var oldest: PlayerProjectile = _mines.pop_front()
		if is_instance_valid(oldest) and not oldest.is_retired():
			_explode(oldest)


func _explode(bullet: PlayerProjectile) -> void:
	if bullet.is_retired():
		return
	_mines.erase(bullet)
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var stats: ProjectileStats = bullet.get_stats()
	var center: Vector2 = bullet.global_position
	var blast_radius: float = rules.mine_blast_radius * stats.blast_radius_multiplier
	if bullet.has_synergy(&"snowball_mine"):
		blast_radius *= lerpf(1.0, rules.snowball_mine_radius, SnowballBehavior.get_growth(bullet))
	for hit: Dictionary in _enemies_near(bullet, blast_radius, MAX_BLAST_TARGETS):
		var target: Object = hit["collider"]
		if target != null and target.has_method(&"take_damage"):
			stats.deal_hit(target, (target as Node2D).global_position, rules.mine_damage_ratio)
	NeonFx.explosion(center, COLOR, blast_radius * 0.4)
	NeonFx.ring(center, COLOR, blast_radius)
	NeonFx.shake(0.12)
	Sfx.play_at(&"fragment", center)
	if bullet.has_synergy(&"mine_shield"):
		for pool: Node in bullet.get_tree().get_nodes_in_group(EnemyProjectilePool.GROUP):
			(pool as EnemyProjectilePool).clear_in_radius(center, blast_radius)
	if bullet.has_synergy(&"mine_fragments"):
		bullet.spawn_fragments(center, stats.fragments * rules.mine_fragments_per_point, 360.0)
	if bullet.has_synergy(&"singularity_mine"):
		BulletWell.open(bullet.get_parent(), center, stats)
	if bullet.has_synergy(&"mine_fire"):
		for i: int in rules.mine_fire_embers:
			var angle: float = TAU * i / rules.mine_fire_embers
			FireTrail.add_ember(center + Vector2.from_angle(angle) * blast_radius * 0.6, stats.damage * rules.fire_damage_ratio)
	if bullet.has_synergy(&"mine_chain"):
		ChainLightning.strike(bullet.get_parent(), center, RID(), stats)
	bullet.retire()


## Enemies (not neutral ships) within `radius` of the bullet.
static func _enemies_near(bullet: PlayerProjectile, radius: float, limit: int) -> Array[Dictionary]:
	if _query == null:
		_query = PhysicsShapeQueryParameters2D.new()
		_query.shape = CircleShape2D.new()
		_query.collision_mask = ENEMY_MASK
		_query.collide_with_areas = true
		_query.collide_with_bodies = true
	(_query.shape as CircleShape2D).radius = radius
	_query.transform = Transform2D(0.0, bullet.global_position)
	var found: Array[Dictionary] = []
	for hit: Dictionary in bullet.get_world_2d().direct_space_state.intersect_shape(_query, limit + 4):
		var collider: Node = hit["collider"] as Node
		if collider != null and not collider.is_in_group(&"neutral"):
			found.append(hit)
			if found.size() >= limit:
				break
	return found
