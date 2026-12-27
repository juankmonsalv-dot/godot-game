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
	await _test_jump(1, Vector2.UP)
	_test_never_back()
	await _test_tunnel_stop()
	await _test_wormhole()
	await _test_jump_north()
	await _test_quiet_dock()
	await _test_no_leftover_gates()
	_test_cruise()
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


## Two places on the first jump (up): the side portal and the one ahead.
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
	_check(route.heading.is_equal_approx(way), "jump %s: the next portals go on that way" % way)
	var far_side: bool = (ship.global_position - now.get_center()).dot(way) < -now.size.x * 0.25
	_check(far_side, "jump %s: the ship comes in from the far side" % way)
	_check(ship.visible and ship.is_physics_processing() and ship.scale.is_equal_approx(Vector2.ONE),
			"jump %s: the ship is back in control" % way)
	_check((parts.backdrop as PixelBackdrop).get_sector() == 1, "jump %s: the backdrop changes sector" % way)
	_check(not route.is_traveling and route.portals.is_empty(), "jump %s: the trip is over" % way)
	(parts.world as Node).free()


## Whatever the direction and the number of places: one portal ahead, none on the wall behind.
func _test_never_back() -> void:
	var route := RouteDirector.new()
	for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		route.heading = way
		for count: int in [1, 2, 3]:
			var nodes: Array[MapNode] = []
			for i: int in count:
				nodes.append(MapNode.new(MapNode.Type.COMBAT, 1, i))
			var outs: Array[Vector2] = []
			for side: RouteDirector.Edge in route.get_sides(nodes):
				outs.append(-RouteDirector.get_inward(side))
			var used: Dictionary = {}
			for out: Vector2 in outs:
				used[out] = true
			_check(outs.has(way) and not outs.has(-way) and used.size() == count,
					"heading %s, %d places: %s" % [way, count, outs])
	route.free()


## A decision stops inside the tunnel; its mouths are all ahead and lead to a full arena.
func _test_tunnel_stop() -> void:
	var parts: Dictionary = _make_world()
	var arena: Arena = parts.arena
	var ship: CharacterBody2D = parts.ship
	var route: RouteDirector = parts.route
	var full: Vector2 = arena.size
	var stop: Array[MapNode] = [MapNode.new(MapNode.Type.DECISION, 1, 0)]
	await _jump(route, stop, 0)
	_check(route.tunnel != null and not arena.visible, "decision: the ship is inside the tunnel")
	_check(ship.visible and ship.is_physics_processing() and ship.scale.is_equal_approx(Vector2.ONE),
			"decision: the ship has control in the tunnel")
	var next: Array[MapNode] = []
	for i: int in 3:
		next.append(MapNode.new([MapNode.Type.SHOP, MapNode.Type.COMBAT, MapNode.Type.ELITE][i], 2, i))
	route.choose_portal(next)
	await process_frame
	var ahead: bool = route.portals.size() == 3
	for portal: RoutePortal in route.portals:
		var to: Vector2 = portal.global_position - ship.global_position
		ahead = ahead and to.dot(route.heading) > portal.radius and arena.get_bounds().grow(1.0).has_point(portal.global_position)
	_check(ahead, "tunnel: three mouths ahead of the ship")
	_check(route.portals[0].global_position.x < route.portals[2].global_position.x, "tunnel: left place on the left")
	route.clear_portals()
	route.is_choosing = false
	await _jump(route, next, 0)
	_check(route.tunnel != null, "tunnel: a shop right after stays in the tunnel")
	await _jump(route, next, 1)
	await create_timer(0.4).timeout
	_check(route.tunnel == null and arena.visible and arena.size == full, "tunnel: the next wave has its full arena")
	_check(arena.get_bounds().has_point(ship.global_position), "tunnel: the ship is inside that arena")
	await _jump(route, stop, 0)
	route.leave_tunnel()
	_check(route.tunnel == null and arena.size == full and arena.get_bounds().has_point(ship.global_position),
			"leave_tunnel: the arena opens around the ship")
	(parts.world as Node).free()


## After a boss: one big wormhole that pulls the ship in and ends in a new arena.
func _test_wormhole() -> void:
	var parts: Dictionary = _make_world()
	var arena: Arena = parts.arena
	var ship: CharacterBody2D = parts.ship
	var route: RouteDirector = parts.route
	route.swallow_time = 0.1
	route.dissolve_time = 0.05
	var old: Rect2 = arena.get_bounds()
	var node := MapNode.new(MapNode.Type.COMBAT, 0, 0)
	var result: Array[MapNode] = [null]
	var chooser: Callable = func() -> void:
		result[0] = await route.choose_wormhole(node, 2)
	chooser.call()
	var hole: WormholePortal = route.portals[0] as WormholePortal
	_check(hole != null and hole.radius > 150.0, "wormhole: one big portal")
	_check(hole.global_position.distance_to(ship.global_position) > hole.radius, "wormhole: never opens on the ship")
	await create_timer(WormholePortal.OPEN_TIME + 0.2).timeout
	_check(result[0] == null, "wormhole: it waits for the ship")
	ship.global_position = hole.global_position + Vector2.RIGHT * hole.radius * 1.5
	var before: float = ship.global_position.distance_to(hole.global_position)
	await create_timer(0.3).timeout
	_check(ship.global_position.distance_to(hole.global_position) < before, "wormhole: it pulls the ship when near")
	ship.global_position = hole.global_position
	var waited: int = 0
	while result[0] == null and waited < 200:
		await create_timer(0.02).timeout
		waited += 1
	await process_frame
	_check(result[0] == node, "wormhole: flying in goes to the next stage")
	_check(not old.intersects(arena.get_bounds()) and arena.get_bounds().has_point(ship.global_position),
			"wormhole: the ship is in a new arena")
	_check(ship.scale.is_equal_approx(Vector2.ONE) and ship.is_physics_processing() and not is_instance_valid(hole),
			"wormhole: control is back and it is gone")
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


## A place without a wave (treasure) opens in a small dock: the next portals
## are close. The next wave gets the full arena back.
func _test_quiet_dock() -> void:
	var parts: Dictionary = _make_world()
	var arena: Arena = parts.arena
	var ship: CharacterBody2D = parts.ship
	var route: RouteDirector = parts.route
	var full: Vector2 = arena.size
	var nodes: Array[MapNode] = [MapNode.new(MapNode.Type.TREASURE, 1, 0)]
	await _jump(route, nodes, 0)
	_check(arena.size == route.quiet_arena_size, "quiet place: small dock (%s)" % arena.size)
	_check(arena.get_bounds().has_point(ship.global_position), "quiet place: the ship is inside the dock")
	var back: Array[MapNode] = [MapNode.new(MapNode.Type.COMBAT, 2, 0)]
	await _jump(route, back, 0)
	_check(arena.size == full, "combat place: full arena again (%s)" % arena.size)
	arena.set_size(route.quiet_arena_size)
	route.restore_arena()
	_check(arena.size == full, "restore_arena: full size before a wave")
	(parts.world as Node).free()


## Every gate of a trip goes away: a leftover one redraws each frame, so the run slows down
## floor after floor (Juan, 2026-12-22).
func _test_no_leftover_gates() -> void:
	var parts: Dictionary = _make_world()
	var route: RouteDirector = parts.route
	for row: int in 3:
		var nodes: Array[MapNode] = [MapNode.new(MapNode.Type.COMBAT, row + 1, 0)]
		await _jump(route, nodes, 0)
	await create_timer(1.0).timeout
	var left: int = route.get_children().filter(func(c: Node) -> bool: return c is RoutePortal).size()
	_check(left == 0, "three jumps leave no gate behind (%d left)" % left)
	(parts.world as Node).free()


## Shift (cruise_held here) speeds the ship up only when cruise is allowed.
func _test_cruise() -> void:
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate() as Player
	player.cruise_held = true
	_check(not player.is_cruising(), "cruise: off during the wave")
	player.cruise_enabled = true
	_check(player.is_cruising(), "cruise: on after the wave with Shift")
	player.cruise_held = false
	_check(player.is_cruising() == Input.is_physical_key_pressed(KEY_SHIFT), "cruise: off without Shift")
	player.free()
