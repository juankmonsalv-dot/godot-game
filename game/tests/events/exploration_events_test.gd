extends SceneTree
## Checks the camera and exploration event pieces inside the real run scene:
## run camera, movable arena, asteroid field, fugitive, ion storm and chase.
## Exits with code 1 on the first failure.
## Run: godot --headless --path game -s res://tests/events/exploration_events_test.gd

var _failed: bool = false


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	change_scene_to_file("res://levels/run/run.tscn")
	_run.call_deferred()


func _run() -> void:
	while current_scene == null:
		await process_frame
	await _wait_physics(2)
	var run: Node = current_scene
	var player: Player = run.get_node("Player")
	var arena: Arena = run.get_node("Arena")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var camera: RunCamera = run.get_node("Camera")
	# Keep the run's own wave and events out of the way.
	# Untyped: EventDirector pulls in the HUD, which needs the autoloads that
	# -s scripts compile before.
	var director: Node = run.get_node("EventDirector")
	director.set(&"event_chance", 0.0)
	director.call(&"stop")
	await _wait_seconds(2.0)
	spawner.stop_wave()
	spawner.set_process(false)
	player.max_hp = 999
	player.heal(999)

	await _test_camera(player, camera)
	await _test_arena(run, arena, spawner)
	await _test_asteroids(run, arena, player)
	_test_still_enemies(run, spawner)
	await _test_fugitive(run, player, arena)
	await _test_ion_storm(run, player, camera, spawner)
	await _test_chase(run, player, camera, arena, spawner)
	await _test_floor_events(run, director, player, camera, arena, spawner)
	if not _failed:
		print("OK: exploration events")
		quit(0)


func _test_camera(player: Player, camera: RunCamera) -> void:
	_check(camera.is_current(), "run camera is the current camera")
	player.global_position = Vector2(500.0, 300.0)
	await _wait_physics(90)
	_check(camera.get_screen_center_position().distance_to(player.global_position) < 260.0,
			"camera follows the ship (look-ahead at most 220)")


func _test_arena(_run_node: Node, arena: Arena, spawner: WaveSpawner) -> void:
	var seen: Array[Rect2] = []
	var on_change := func(bounds: Rect2) -> void: seen.append(bounds)
	arena.bounds_changed.connect(on_change)
	arena.set_size(Vector2(4000.0, 4000.0))
	_check(arena.get_bounds().size == Vector2(4000.0, 4000.0), "arena grows")
	_check(spawner.spawn_bounds.size.x > 3800.0, "spawner bounds follow the arena")
	arena.set_center(Vector2(960.0, 0.0))
	_check(absf(arena.get_bounds().get_center().x - 960.0) < 1.0, "arena moves")
	arena.set_center(Vector2.ZERO)
	arena.set_size(Vector2(2400.0, 2400.0))
	_check(seen.size() == 4, "bounds_changed on every change")
	arena.bounds_changed.disconnect(on_change)


func _test_asteroids(run: Node, arena: Arena, player: Player) -> void:
	player.global_position = Vector2.ZERO
	var field := AsteroidField.new()
	run.add_child(field)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var placed: int = field.generate(arena.get_bounds().grow(-100.0), 20, rng, Vector2.ZERO, 300.0)
	_check(placed >= 12, "asteroids fit (%d)" % placed)
	_check(not field.is_blocked(Vector2.ZERO), "ship spot kept clear")
	await _wait_physics(2)
	# Any rock blocks a ray on the world layer: bullets, enemy bullets and the
	# laser all stop on that layer.
	var rock_center: Vector2 = field.global_position + (field.get_child(0) as CollisionShape2D).position
	var query := PhysicsRayQueryParameters2D.create(rock_center + Vector2(400.0, 0.0), rock_center, 1 << 4)
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(query)
	_check(not hit.is_empty() and hit["collider"] == field, "rocks block shots on the world layer")
	# A real player bullet stops on the rock.
	var bullet: PlayerProjectile = Player.PROJECTILE_SCENE.instantiate()
	run.add_child(bullet)
	bullet.setup(rock_center + Vector2(300.0, 0.0), Vector2.LEFT, 900.0, 1, 2.0)
	await _wait_physics(40)
	_check(not is_instance_valid(bullet) or not bullet.visible or bullet.global_position.x > rock_center.x,
			"player bullet does not pass through a rock")
	field.clear()
	await _wait_physics(1)
	_check(field.get_count() == 0 and field.get_child_count() == 0, "field clears")
	field.queue_free()


## An enemy that never moves must not appear inside a rock: nothing could hit it.
func _test_still_enemies(run: Node, spawner: WaveSpawner) -> void:
	var field := AsteroidField.new()
	run.add_child(field)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	field.generate(spawner.spawn_bounds, 20, rng, Vector2.ZERO, 300.0)
	var data: EnemyData = load("res://data/enemies/anemone.tres")
	var stuck: int = 0
	for i: int in field.get_count():
		var enemy: Enemy = spawner._spawn_enemy(data, field.to_global(field._centers[i]))
		if AsteroidField.touches_any(enemy.global_position, data.radius) \
				or not spawner.spawn_bounds.has_point(enemy.global_position):
			stuck += 1
	_check(field.get_count() > 10 and stuck == 0, "still enemies appear outside the rocks (%d inside)" % stuck)
	spawner._despawn_enemies()
	field.free()


func _test_fugitive(run: Node, player: Player, arena: Arena) -> void:
	player.global_position = Vector2.ZERO
	var fugitive := Fugitive.new()
	run.add_child(fugitive)
	var caught: Array[bool] = [false]
	fugitive.caught.connect(func(_f: Fugitive) -> void: caught[0] = true)
	fugitive.start(player, Vector2(200.0, 0.0), arena.get_bounds())
	await _wait_physics(60)
	_check(fugitive.global_position.distance_to(player.global_position) > 300.0, "fugitive runs away")
	_check(arena.get_bounds().has_point(fugitive.global_position), "fugitive stays in the arena")
	# Weapons find it like an enemy (layer 2).
	_check(fugitive.collision_layer == 1 << 1, "fugitive is on the enemy layer")
	fugitive.take_damage(fugitive.max_health)
	_check(caught[0] and not fugitive.is_running, "destroying it emits caught")
	var runner := Fugitive.new()
	runner.escape_time = 0.3
	run.add_child(runner)
	var escaped: Array[bool] = [false]
	runner.escaped.connect(func(_f: Fugitive) -> void: escaped[0] = true)
	runner.start(player, Vector2(600.0, 0.0), arena.get_bounds())
	await _wait_physics(80)
	_check(escaped[0], "fugitive escapes when time runs out")
	fugitive.queue_free()
	runner.queue_free()


func _test_ion_storm(run: Node, player: Player, camera: RunCamera, spawner: WaveSpawner) -> void:
	var storm := IonStorm.new()
	storm.fade_time = 0.2
	run.add_child(storm)
	var pool: EnemyProjectilePool = spawner.get_projectile_pool()
	storm.start(player, camera, pool)
	await _wait_seconds(0.5)
	_check(storm.get_strength() > 0.99, "dark falls in")
	_check(pool.z_index == IonStorm.BULLET_Z, "enemy bullets glow above the dark")
	pool.fire(Vector2(123.0, 45.0), Vector2.RIGHT, 100.0, 1, 0.5, Color.RED)
	var found: bool = false
	for shot: Vector3 in pool.recent_shots:
		if is_equal_approx(shot.x, 123.0) and is_equal_approx(shot.y, 45.0):
			found = true
	_check(found, "shots are remembered while the storm lasts")
	storm.stop()
	await _wait_seconds(0.6)
	_check(not storm.visible and pool.z_index == 0 and not pool.track_recent_shots, "storm lifts and restores bullets")
	pool.clear()
	storm.queue_free()


func _test_chase(run: Node, player: Player, camera: RunCamera, arena: Arena, spawner: WaveSpawner) -> void:
	player.global_position = Vector2.ZERO
	camera.snap_to_target()
	var chase := ChaseScroll.new()
	run.add_child(chase)
	var start_center: Vector2 = camera.get_screen_center_position()
	chase.start(player, camera, arena, spawner, Vector2.RIGHT)
	_check(not arena.is_active(), "arena switches off")
	await _wait_physics(120)
	var moved: float = camera.get_screen_center_position().distance_to(start_center)
	_check(moved < 1.0, "camera stays still, only the world flies past (%.0f)" % moved)
	_check(absf(PixelBackdrop.drift.x - chase.scroll_speed * 2.0) < 30.0,
			"backdrop drifts at the chase speed (%.0f)" % PixelBackdrop.drift.x)
	var view: Rect2 = camera.get_view_rect()
	_check(view.grow(1.0).has_point(player.global_position), "ship stays on screen")
	_check(view.grow(48.0).encloses(arena.get_bounds()), "arena (beacons) fits the screen")
	_check(spawner.spawn_bounds.get_center().x > view.get_center().x, "squads appear ahead")
	chase.stop()
	await _wait_physics(2)
	_check(arena.is_active(), "arena comes back")
	_check(arena.get_bounds().has_point(player.global_position), "arena is around the ship")
	_check(spawner.spawn_bounds.has_point(arena.get_bounds().get_center()), "spawner bounds back on the arena")
	_check(not camera.is_scrolling, "camera follows again")
	_check(PixelBackdrop.drift == Vector2.ZERO, "backdrop drift reset")
	chase.queue_free()


## Each event .tres runs through the real EventDirector and cleans up after.
func _test_floor_events(run: Node, director: Node, player: Player, camera: RunCamera,
		arena: Arena, spawner: WaveSpawner) -> void:
	var wave: Resource = load("res://data/waves/floor_02.tres")
	var arena_size: Vector2 = arena.size
	var pool: EnemyProjectilePool = spawner.get_projectile_pool()
	for id: String in ["chase", "asteroid_field", "ion_storm", "hunt"]:
		player.global_position = arena.get_bounds().get_center()
		camera.snap_to_target()
		var event_data: Resource = load("res://data/events/%s.tres" % id)
		_check(event_data != null and event_data.get(&"scene") != null, "%s: data and scene load" % id)
		director.call(&"start_floor", wave, event_data)
		await _wait_physics(30)
		var node: Node = director.get(&"current_event")
		_check(node != null and node.get(&"is_running"), "%s: event runs" % id)
		match id:
			"chase":
				_check(camera.is_scrolling and not arena.is_active(), "chase: screen scrolls")
			"asteroid_field":
				_check(node.call(&"get_field").get_count() >= 10, "asteroids: rocks placed")
			"ion_storm":
				_check(pool.z_index == IonStorm.BULLET_Z, "ion storm: dark is on")
			"hunt":
				_check(arena.size.x > arena_size.x, "hunt: arena grows")
				var fugitive: Fugitive = node.call(&"get_fugitive")
				_check(fugitive.is_running, "hunt: fugitive runs")
				_check(run.get_node("RunHud").get_children().any(func(c: Node) -> bool: return c is OffscreenIndicator),
						"hunt: edge arrow on the HUD")
				fugitive.take_damage(999)
		spawner.stop_wave()
		var result: Variant = director.call(&"end_floor")
		await _wait_physics(2)
		_check(not camera.is_scrolling and arena.is_active(), "%s: camera and arena back" % id)
		_check(pool.z_index == 0 and not pool.track_recent_shots, "%s: bullets back to normal" % id)
		_check(arena.size == arena_size, "%s: arena size back" % id)
		_check(arena.get_bounds().has_point(player.global_position), "%s: ship inside the arena" % id)
		_check(result != null, "%s: reward paid" % id)
		if id == "hunt":
			_check(not run.get_node("RunHud").get_children().any(func(c: Node) -> bool: return c is OffscreenIndicator),
					"hunt: edge arrow removed")


func _wait_physics(count: int) -> void:
	for i: int in count:
		await physics_frame


func _wait_seconds(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(condition: bool, label: String) -> void:
	if _failed:
		return
	if not condition:
		_failed = true
		push_error("Exploration events test failed: " + label)
		quit(1)
