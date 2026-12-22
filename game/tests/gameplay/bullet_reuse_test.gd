extends SceneTree
## Reused player bullets (issue #216): a retired bullet leaves the tree, comes back from
## create() clean, and only bullets made by create() are kept.
## Run: godot --headless --path game -s res://tests/gameplay/bullet_reuse_test.gd
## Exits with code 1 if any check fails.

var _failures: int = 0
var _world: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_world = Node2D.new()
	root.add_child(_world)
	await _test_reuse()
	await _test_by_hand()
	_test_clear()
	_world.free()
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _stats(size: float, lifetime: float) -> ProjectileStats:
	var stats := ProjectileStats.new()
	stats.size = size
	stats.lifetime = lifetime
	stats.speed = 100.0
	return stats


func _test_reuse() -> void:
	var bullet: PlayerProjectile = PlayerProjectile.create()
	bullet.setup_with_stats(Vector2(5.0, 5.0), Vector2.RIGHT, _stats(3.0, 100.0))
	_world.add_child(bullet)
	await physics_frame
	# Everything a behaviour can leave behind.
	bullet.shooter = _world
	bullet.modulate = Color.RED
	bullet.memo[&"mine_drop"] = true
	bullet.phase = 1
	bullet.ignore(RID())
	bullet.park()
	(bullet.get_node(^"Body") as Sprite2D).hide()
	bullet.retire()
	bullet.retire()
	_check(bullet.is_retired(), "a retired bullet says so at once")
	await physics_frame
	await process_frame
	_check(_world.get_child_count() == 0 and PlayerProjectile.get_free_count() == 1, "it leaves the tree once and waits")
	var again: PlayerProjectile = PlayerProjectile.create()
	_check(again == bullet and PlayerProjectile.get_free_count() == 0, "create() hands it back")
	again.setup_with_stats(Vector2.ZERO, Vector2.DOWN, _stats(1.0, 0.1))
	_world.add_child(again)
	_check(not again.is_retired() and not again.parked and again.memo.is_empty() and again.phase == 0
			and again.age == 0.0 and again.shooter == null, "its state is clean")
	_check(again.modulate == Color.WHITE and (again.get_node(^"Body") as Sprite2D).visible, "its look is clean")
	_check(is_equal_approx(again.get_hit_radius(), _stats(1.0, 0.1).get_radius()), "it has the new size")
	await physics_frame
	await physics_frame
	_check(again.global_position.y > 0.0 and is_zero_approx(again.global_position.x), "it flies the new way")
	for i: int in 12:
		await physics_frame
	_check(_world.get_child_count() == 0 and PlayerProjectile.get_free_count() == 1, "it retires again at the end of its life")


func _test_by_hand() -> void:
	var bullet: PlayerProjectile = Player.PROJECTILE_SCENE.instantiate()
	bullet.setup_with_stats(Vector2.ZERO, Vector2.RIGHT, _stats(1.0, 100.0))
	_world.add_child(bullet)
	bullet.retire()
	await process_frame
	await process_frame
	_check(not is_instance_valid(bullet), "a bullet instantiated by hand is freed")


func _test_clear() -> void:
	PlayerProjectile.clear_free()
	_check(PlayerProjectile.get_free_count() == 0, "clear_free() empties the reserve")
