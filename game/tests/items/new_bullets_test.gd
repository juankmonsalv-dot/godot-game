extends SceneTree
## Bullet behaviours of issue #196: snowball, helix, singularity, wall portal,
## mitosis, laser web and fire trail, plus their combos.
## Run: godot --headless --path game -s res://tests/items/new_bullets_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")

var _failures: int = 0
var _world: Node2D
var _player: Player


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_resolve()
	await _test_snowball()
	await _test_helix()
	await _test_singularity()
	await _test_wall_portal()
	await _test_mitosis()
	await _test_laser_web()
	await _test_fire_trail()
	await _test_everything_together()
	print("New bullets: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _setup(ids: Array[String]) -> void:
	if _world != null:
		_world.free()
	_world = Node2D.new()
	root.add_child(_world)
	current_scene = _world
	_player = PLAYER_SCENE.instantiate()
	_player.projectile_parent = _world
	_world.add_child(_player)
	for id: String in ids:
		(load("res://data/items/%s.tres" % id) as ItemData).apply_to(_player)
	await _frames(2)


func _fire(at: Vector2 = Vector2(30.0, 0.0), direction: Vector2 = Vector2.RIGHT) -> PlayerProjectile:
	var bullet: PlayerProjectile = PROJECTILE_SCENE.instantiate()
	bullet.setup_with_stats(at, direction, _player.get_projectile_stats())
	bullet.shooter = _player
	_world.add_child(bullet)
	return bullet


func _add_enemy(at: Vector2) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	_world.add_child(enemy)
	enemy.activate(CHASER, _player, at)
	enemy.max_health = 100000
	enemy.health = 100000
	return enemy


func _add_wall(x: float) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1 << 4
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40.0, 2000.0)
	shape.shape = rect
	wall.add_child(shape)
	wall.position.x = x
	_world.add_child(wall)


func _bullets() -> Array[PlayerProjectile]:
	var found: Array[PlayerProjectile] = []
	for child: Node in _world.get_children():
		if child is PlayerProjectile and not child.is_queued_for_deletion():
			found.append(child)
	return found


func _test_resolve() -> void:
	var stats := ProjectileStats.new()
	stats.behaviors = [MineBehavior.new(), SnowballBehavior.new(), WallPortalBehavior.new(), HelixBehavior.new()]
	BulletSynergies.resolve(stats)
	_check(stats.behaviors[0] is WallPortalBehavior, "the portal acts on walls before the mine")
	_check(stats.motion is HelixBehavior, "helix moves the bullet when nothing stronger does")
	_check(stats.synergies.has(&"snowball_mine"), "snowball + mine is a synergy")


func _test_snowball() -> void:
	await _setup(["snowball"])
	var bullet: PlayerProjectile = _fire()
	var size: float = bullet.get_stats().size
	var damage: float = bullet.get_stats().damage
	await _frames(60)
	_check(is_equal_approx(bullet.get_stats().size, size * 5.0) and is_equal_approx(bullet.get_stats().damage, damage * 2.2),
			"Bola de nieve grows to x5 size and x2.2 damage")


func _test_helix() -> void:
	await _setup(["helix_barrel"])
	_check(_player.get_projectile_stats().count == 2, "Cañón helicoidal fires one more bullet")
	var first: PlayerProjectile = _fire()
	var second: PlayerProjectile = _fire()
	var widest: float = 0.0
	var mirrored: bool = true
	for i: int in 40:
		await physics_frame
		widest = maxf(widest, absf(first.global_position.y))
		mirrored = mirrored and absf(first.global_position.y + second.global_position.y) < 1.0
	_check(widest > 20.0 and widest < 32.0, "it weaves %.0f px to each side" % widest)
	_check(mirrored and first.global_position.x > 400.0, "a pair mirrors each other and still flies forward")


func _test_singularity() -> void:
	await _setup(["singularity_core"])
	var enemy: Enemy = _add_enemy(Vector2(400.0, 300.0))
	enemy.set_physics_process(true)
	enemy.set_speed_factor(0.0)
	BulletWell.open(_world, Vector2(400.0, 200.0))
	await _frames(45)
	_check(enemy.global_position.distance_to(Vector2(400.0, 200.0)) < 60.0,
			"the well drags an enemy in (%.0f px left)" % enemy.global_position.distance_to(Vector2(400.0, 200.0)))
	await _frames(30)
	_check(BulletWell.get_count() == 0, "and closes")
	await _frames(45)
	_fire()
	for i: int in 200:
		await physics_frame
		if BulletWell.get_count() > 0:
			break
	_check(BulletWell.get_count() == 1, "a bullet opens one where it ends")


func _test_wall_portal() -> void:
	await _setup(["wall_portal"])
	_add_wall(400.0)
	_add_wall(-400.0)
	await _frames(2)
	var bullet: PlayerProjectile = _fire()
	var crossed: int = 0
	var last: float = bullet.global_position.x
	for i: int in 300:
		await physics_frame
		if not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			break
		if bullet.global_position.x < last - 100.0:
			crossed += 1
		last = bullet.global_position.x
	_check(crossed == 2, "the bullet comes out of the opposite wall twice (%d)" % crossed)


func _test_mitosis() -> void:
	await _setup(["mitosis"])
	var damage: float = _player.get_projectile_stats().damage
	_fire()
	await _frames(40)
	var bullets: Array[PlayerProjectile] = _bullets()
	_check(bullets.size() == 3, "one bullet becomes three (%d)" % bullets.size())
	var right: bool = true
	for bullet: PlayerProjectile in bullets:
		right = right and is_equal_approx(bullet.get_stats().damage, damage * 0.6)
	_check(right, "each with 60 % of the damage")
	await _frames(20)
	_check(_bullets().size() == 3, "and they do not divide again")


func _test_laser_web() -> void:
	await _setup(["laser_web"])
	var enemy: Enemy = _add_enemy(Vector2(500.0, 0.0))
	enemy.set_speed_factor(0.0)
	await _frames(2)
	for y: float in [-70.0, 70.0]:
		_fire(Vector2(300.0, y))
	await _frames(4)
	_check(LaserWeb.get_beam_count() == 1, "two bullets share one beam (%d)" % LaserWeb.get_beam_count())
	await _frames(40)
	_check(enemy.health < 100000, "the beam burns an enemy no bullet touches")


func _test_fire_trail() -> void:
	await _setup(["fire_trail"])
	_fire()
	await _frames(20)
	_check(FireTrail.get_ember_count() > 5, "the bullet leaves embers (%d)" % FireTrail.get_ember_count())
	var enemy: Enemy = _add_enemy(Vector2(150.0, 0.0))
	enemy.set_speed_factor(0.0)
	await _frames(30)
	_check(enemy.health < 100000, "embers burn who stands on them")
	await _frames(150)
	_check(FireTrail.get_ember_count() == 0, "and go out")
	var rules: BulletSynergies = BulletSynergies.get_rules()
	for i: int in rules.fire_max_embers * 2:
		FireTrail.add_ember(Vector2(i * 4.0, 300.0), 1.0)
	_check(FireTrail.get_ember_count() == rules.fire_max_embers, "a flood of embers keeps the newest")
	var trail: MultiMeshInstance2D = _world.get_node(^"FireTrail")
	_check(trail.visible and trail.get_child_count() == 0, "one node draws them all")
	await _frames(100)
	_check(FireTrail.get_ember_count() == 0 and not trail.visible, "and nothing is left to draw")


## Every behaviour at once must stay bounded and leave nothing behind.
func _test_everything_together() -> void:
	await _setup(["snowball", "helix_barrel", "fire_trail", "wall_portal", "mitosis", "singularity_core",
			"laser_web", "orbit_ring", "boomerang", "minelayer", "lead_shield", "shrapnel_core", "ricochet"])
	_add_wall(500.0)
	_add_wall(-500.0)
	for i: int in 12:
		_add_enemy(Vector2.from_angle(TAU * i / 12.0) * 350.0)
	for i: int in 60:
		_fire(Vector2(30.0, 0.0), Vector2.from_angle(i * 0.7))
		await _frames(3)
	var rules: BulletSynergies = BulletSynergies.get_rules()
	_check(LaserWeb.get_beam_count() <= rules.web_max_beams + 1, "beams stay capped (%d)" % LaserWeb.get_beam_count())
	_check(FireTrail.get_ember_count() <= rules.fire_max_embers, "embers stay capped (%d)" % FireTrail.get_ember_count())
	_check(MineBehavior.get_mine_count() <= rules.mine_max, "mines stay capped (%d)" % MineBehavior.get_mine_count())
	print("  info %d bullets alive with everything on" % _bullets().size())
	_world.free()
	_world = null
	_check(OrbitBehavior.orbiting_count == 0 and BulletWell.get_count() == 0, "a freed world releases every counter")
