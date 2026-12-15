extends SceneTree
## Jumping through a portal is a trip to a new arena: the arena moves the way
## the gate faced (west = left, north = up, east = right), the ship comes out
## on the far side of the new one (left jump = right side) with control back,
## and the backdrop moves to another sector of the stage.
## Run: godot --headless --path game -s res://tests/map/portal_travel_test.gd
## Exits with code 1 if any check fails.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_jump(0, Vector2.LEFT)
	await _test_jump(1, Vector2.RIGHT)
	await _test_jump_north()
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


## Arena, ship, backdrop and route director, fast trip.
func _make_world() -> Dictionary:
	var world := Node2D.new()
	root.add_child(world)
	var arena := Arena.new()
	world.add_child(arena)
	var ship := CharacterBody2D.new()
	world.add_child(ship)
	var backdrop := PixelBackdrop.new()
	world.add_child(backdrop)
	var route := RouteDirector.new()
	route.arena = arena
	route.player = ship
	route.backdrop = backdrop
	route.dive_time = 0.05
	route.tunnel_time = 0.1
	route.arrive_time = 0.05
	world.add_child(route)
	return {"world": world, "arena": arena, "ship": ship, "route": route, "backdrop": backdrop}


func _jump(route: RouteDirector, nodes: Array[MapNode], pick: int) -> MapNode:
	var result: Array[MapNode] = [null]
	var chooser: Callable = func() -> void:
		result[0] = await route.choose_portal(nodes)
	chooser.call()
	for i: int in 3:
		await process_frame
	route.choose(nodes[pick], true)
	var waited: int = 0
	while result[0] == null and waited < 2000:
		await create_timer(0.02).timeout
		waited += 1
	return result[0]


## Two places: west and east portals.
func _test_jump(pick: int, way: Vector2) -> void:
	var parts: Dictionary = _make_world()
	var arena: Arena = parts.arena
	var ship: CharacterBody2D = parts.ship
	var route: RouteDirector = parts.route
	var nodes: Array[MapNode] = [MapNode.new(MapNode.Type.COMBAT, 1, 0), MapNode.new(MapNode.Type.ELITE, 1, 2)]
	var old: Rect2 = arena.get_bounds()
	var chosen: MapNode = await _jump(route, nodes, pick)
	var now: Rect2 = arena.get_bounds()
	var moved: Vector2 = now.get_center() - old.get_center()
	_check(chosen == nodes[pick], "jump %s returns the chosen place" % way)
	_check(moved.normalized().is_equal_approx(way) and moved.length() > old.size.x,
			"jump %s: the new arena opens that way (moved %s)" % [way, moved])
	_check(now.has_point(ship.global_position), "jump %s: the ship is inside the new arena" % way)
	var far_side: bool = (ship.global_position - now.get_center()).dot(way) < -now.size.x * 0.25
	_check(far_side, "jump %s: the ship comes in from the far side" % way)
	_check(ship.visible and ship.is_physics_processing() and ship.scale.is_equal_approx(Vector2.ONE),
			"jump %s: the ship is back in control" % way)
	_check((parts.backdrop as PixelBackdrop).get_sector() == 1, "jump %s: the backdrop changes sector" % way)
	_check(not route.is_traveling and route.portals.is_empty(), "jump %s: the trip is over" % way)
	(parts.world as Node).free()


## One place: the north portal, the arena goes up.
func _test_jump_north() -> void:
	var parts: Dictionary = _make_world()
	var arena: Arena = parts.arena
	var route: RouteDirector = parts.route
	var nodes: Array[MapNode] = [MapNode.new(MapNode.Type.COMBAT, 1, 0)]
	var old: Rect2 = arena.get_bounds()
	await _jump(route, nodes, 0)
	var moved: Vector2 = arena.get_bounds().get_center() - old.get_center()
	_check(moved.normalized().is_equal_approx(Vector2.UP), "jump north: the new arena opens above (%s)" % moved)
	(parts.world as Node).free()
