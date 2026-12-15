extends SceneTree
## Nothing that ends a floor appears on top of the ship: item rows keep their
## distance even with the ship against a wall or in a corner, and a portal
## the ship is already inside does not jump until the ship leaves and comes
## back. Portals sit on the arena wall and face into it.
## Run: godot --headless --path game -s res://tests/map/spawn_clearance_test.gd
## Exits with code 1 if any check fails.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_item_row_keeps_away()
	await _test_portal_needs_leaving()
	_test_portal_on_wall()
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _test_item_row_keeps_away() -> void:
	var offer := ItemOffer.new()
	offer.bounds = Rect2(-1100, -1100, 2200, 2200)
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(0, -1090), Vector2(0, 1090),
			Vector2(-1090, 0), Vector2(1090, 0), Vector2(-1090, -1090), Vector2(1090, 1090),
			Vector2(-1090, 1090), Vector2(1090, -1090)]
	for count: int in [1, 2, 3]:
		var worst: float = INF
		var inside: bool = true
		for ship: Vector2 in spots:
			for point: Vector2 in offer.get_row(count, ship):
				worst = minf(worst, point.distance_to(ship))
				inside = inside and offer.bounds.grow(0.5).has_point(point)
		_check(worst >= offer.min_distance, "%d items never appear near the ship (closest %.0f px)" % [count, worst])
		_check(inside, "%d items stay inside the arena" % count)
	var free: Array[Vector2] = offer.get_row(2, Vector2.ZERO)
	_check(free[0].y < 0.0 and is_equal_approx(free[0].y, offer.offset.y), "with room, the row appears in front as before")
	offer.free()


func _test_portal_needs_leaving() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var ship := Node2D.new()
	world.add_child(ship)
	var portal: RoutePortal = load("res://entities/route/route_portal.gd").new() as RoutePortal
	portal.target = ship
	var jumps: Array[int] = [0]
	portal.entered.connect(func(_p: RoutePortal) -> void: jumps[0] += 1)
	world.add_child(portal)
	var wait: float = RoutePortal.ARM_DELAY + 0.2
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(wait * 1000.0):
		await process_frame
	_check(portal.is_armed and jumps[0] == 0, "a portal opening under the ship does not pull it in")
	ship.global_position = Vector2(0, 400)
	await _frames(2)
	ship.global_position = Vector2(0, 10)
	await _frames(2)
	_check(jumps[0] == 1, "after leaving the gate, flying back in jumps")
	world.free()


func _test_portal_on_wall() -> void:
	var route := RouteDirector.new()
	var bounds := Rect2(-1200, -1200, 2400, 2400)
	for side: int in [RouteDirector.Edge.WEST, RouteDirector.Edge.NORTH, RouteDirector.Edge.EAST]:
		var point: Vector2 = route.get_edge_point(side, route.portal_inset)
		var on_wall: bool = is_equal_approx(point.x, bounds.position.x) or is_equal_approx(point.x, bounds.end.x) \
				or is_equal_approx(point.y, bounds.position.y)
		_check(on_wall, "portal %d sits on the wall" % side)
		var inward: Vector2 = RouteDirector.get_inward(side)
		_check(inward.dot(bounds.get_center() - point) > 0.0, "portal %d faces into the arena" % side)
	route.free()
