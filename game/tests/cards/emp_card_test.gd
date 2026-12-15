extends SceneTree
## EMP cards (#106): Pulso EMP and Repulsor push enemy bullets near the ship
## away from it and slow them; bullets outside the radius are untouched.
## Run: godot --headless --path game -s res://tests/cards/emp_card_test.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var pool := EnemyProjectilePool.new()
	pool.prewarm_count = 4
	world.add_child(pool)
	var ship := Node2D.new()
	world.add_child(ship)
	ship.global_position = Vector2(500.0, 500.0)
	# One bullet flying at the ship from the right, one far away.
	pool.fire(Vector2(600.0, 500.0), Vector2.LEFT, 200.0, 1, 5.0, Color.RED)
	pool.fire(Vector2(1400.0, 500.0), Vector2.LEFT, 200.0, 1, 5.0, Color.RED)
	await physics_frame
	var near: EnemyProjectile = null
	var far: EnemyProjectile = null
	for child: Node in pool.get_children():
		var p: EnemyProjectile = child as EnemyProjectile
		if p != null and p.is_active:
			if p.global_position.x < 1000.0:
				near = p
			else:
				far = p
	_check(near != null and far != null, "two bullets in flight")
	var emp: CardData = load("res://data/cards/emp_burst.tres")
	var buffs := StatBuffs.new()
	emp.play(ship, buffs)
	var near_x: float = near.global_position.x
	var far_x: float = far.global_position.x
	for i: int in 10:
		await physics_frame
	_check(near.global_position.x > near_x, "near bullet now flies away from the ship")
	_check(far.global_position.x < far_x, "far bullet keeps flying at the ship")
	_check(emp.uses == 1 and emp.rarity == CardData.Rarity.COMMON, "Pulso EMP: common, one use")
	var repulsor: CardData = load("res://data/cards/repulsor.tres")
	_check(repulsor.uses >= 3 and repulsor.cost == 0, "Repulsor: free and reusable")
	print("emp_card_test: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", message)
