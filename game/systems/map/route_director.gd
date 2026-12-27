class_name RouteDirector
extends Node2D
## Picks the route in the arena instead of on a map screen:
##   start_beacons(nodes)  during a wave: one RouteBeacon per next place;
##                         capturing one reveals that place (node.revealed).
##   stop_beacons()        when the wave ends: uncaptured signals are lost.
##   await choose_portal(nodes) -> MapNode   at the end of the floor: one
##                         RoutePortal per next place, "?" if not revealed;
##                         returns the place the ship flew into.
## RunMap calls choose_portal; the run calls the beacon pair. Children live in
## world coordinates and follow the arena when it moves.
## Portals open ON the arena's walls, like doors to another map. The ship always
## moves on (Juan, 2026-12-27): one portal is ahead, in the direction of the last
## jump (`heading`), the others on the side walls; never on the wall it came in by.
## The ship must leave a gate once after it opens (RoutePortal.is_clear).
## Beacons appear anywhere in the arena (Juan, 2026-12-15).
## Jumping through a portal is a trip, not a cut (Juan, 2026-12-15): the ship
## dives into the gate, flies through a tunnel the way the gate faced (west =
## left, north = up, east = right), a new arena opens there and the ship comes
## out of a gate on its far wall (left jump = enters from the right). The
## backdrop moves to another sector of the stage meanwhile. choose_portal
## returns once the ship is in; the run then shows the floor banner.
## Decision, merchant and workshop happen inside the tunnel (Juan, 2026-12-27):
## the ship stays in a TunnelRoom, and the next choose_portal opens its mouths at
## the far end, so it is one trip with a stop instead of two jumps.
## After a boss, choose_wormhole opens one huge WormholePortal to the next stage.

## Clockwise: the next one is a right turn.
enum Edge { WEST, NORTH, EAST, SOUTH }

signal beacon_captured(node: MapNode)
signal portal_entered(node: MapNode)
## The ship came out of the tunnel in the new arena.
signal travel_finished

const BEACON_SCRIPT: GDScript = preload("res://entities/route/route_beacon.gd")
const PORTAL_SCRIPT: GDScript = preload("res://entities/route/route_portal.gd")
const INDICATOR_SCRIPT: GDScript = preload("res://ui/hud/offscreen_indicator.gd")

@export var player: Node2D
@export var arena: Arena
## Off-screen arrows go here (the RunHud). Optional.
@export var hud: CanvasLayer
@export var run_map: RunMap
## For the special beacons: guardians and ambush, and the scrap they pay. Optional.
@export var spawner: WaveSpawner
@export var scrap: ScrapField
## Seconds after the wave starts before the signals appear.
@export_range(0.0, 30.0) var beacon_delay: float = 4.0
@export_range(1.0, 15.0) var capture_time: float = 3.0
## Distance from the arena edge to the portals (0 = set into the wall).
@export var portal_inset: float = 0.0
## Beacons keep at least this far from the ship and from each other.
@export var beacon_spacing: float = 420.0

@export_group("Special beacons")
## Chance that a beacon is one of the special kinds (BeaconKind).
@export_range(0.0, 1.0) var special_chance: float = 0.45
@export var special_from_floor: int = 3

@export_group("Travel")
## Portal jumps move to a new arena (false = the old instant jump).
@export var travel_enabled: bool = true
## The stage scenery: it changes sector on each jump. Optional.
@export var backdrop: PixelBackdrop
## Open space between the old arena's wall and the new one's.
@export var travel_gap: float = 1600.0
## Seconds diving into the gate, crossing the tunnel and coming out.
@export var dive_time: float = 0.35
@export var tunnel_time: float = 1.0
@export var arrive_time: float = 0.6
## How far into the new arena the ship glides before the player has control.
@export var arrive_depth: float = 360.0
## Trip screen over the tunnel (TravelOverlay): floor ahead, destination and a tip.
@export var travel_screen: bool = true
## Places without a wave outside the tunnel (treasure) open in a small
## dock, so the next portals are close: the pilot already made the choice.
## Zero keeps the full arena.
@export var quiet_arena_size: Vector2 = Vector2(1200.0, 1200.0)

@export_group("Tunnel stop")
## Decision, merchant and workshop inside the tunnel (false = in the dock).
@export var tunnel_stops: bool = true
## Free space along and across the tunnel, flying sideways and flying up or down
## (the screen is wider than tall). The mouths must be in sight from the start.
@export var tunnel_size_sideways: Vector2 = Vector2(620.0, 440.0)
@export var tunnel_size_upright: Vector2 = Vector2(310.0, 780.0)
@export var tunnel_enter_time: float = 0.5
@export var tunnel_mouth_radius: float = 46.0

@export_group("Wormhole")
@export var swallow_time: float = 0.9
@export var dissolve_time: float = 0.6

var rng := RandomNumberGenerator.new()
## Where the last jump went: the portals ahead open on that side.
var heading: Vector2 = Vector2.UP
## The tunnel the ship is stopped in, or null.
var tunnel: TunnelRoom
var beacons: Array[RouteBeacon] = []
var portals: Array[RoutePortal] = []
## Kinds of the next beacons, in order, instead of rolling them (tests, debug).
var forced_kinds: Array[BeaconKind.Type] = []
var is_choosing: bool = false
var is_traveling: bool = false

var _pending: Array[MapNode] = []
var _beacon_timer: SceneTreeTimer
var _indicators: Array[Node] = []
## Arena center when the beacons were placed: they move with the arena.
var _arena_anchor: Vector2 = Vector2.ZERO
## Arena size of combat places (taken the first time the arena shrinks).
var _full_arena_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	rng.randomize()


## True for places that have no wave: the ship only passes through.
static func is_quiet(node: MapNode) -> bool:
	return node != null and node.type in [MapNode.Type.DECISION, MapNode.Type.SHOP,
			MapNode.Type.WORKSHOP, MapNode.Type.TREASURE]


## Size of the arena that opens for `node` at the end of the trip.
func get_arena_size_for(node: MapNode) -> Vector2:
	if arena == null:
		return Vector2.ZERO
	var full: Vector2 = _full_arena_size if _full_arena_size != Vector2.ZERO else arena.size
	if is_quiet(node) and quiet_arena_size.x > 0.0 and quiet_arena_size.y > 0.0:
		return Vector2(minf(quiet_arena_size.x, full.x), minf(quiet_arena_size.y, full.y))
	return full


## True for the places visited inside the tunnel. A treasure needs room to pick from.
func stops_in_tunnel(node: MapNode) -> bool:
	return tunnel_stops and is_quiet(node) and node.type != MapNode.Type.TREASURE


## Back to the full arena (a wave starts). Growing never traps the ship.
func restore_arena() -> void:
	leave_tunnel()
	if arena != null and _full_arena_size != Vector2.ZERO and arena.size != _full_arena_size:
		arena.set_size(_full_arena_size)


func _process(_delta: float) -> void:
	if arena == null or beacons.is_empty():
		return
	var center: Vector2 = arena.get_bounds().get_center()
	if center != _arena_anchor:
		var shift: Vector2 = center - _arena_anchor
		for beacon: RouteBeacon in beacons:
			beacon.global_position += shift
		_arena_anchor = center
	var roam: Rect2 = _beacon_area()
	for beacon: RouteBeacon in beacons:
		beacon.roam_bounds = roam
		if not beacon.is_captured:
			BeaconEffects.on_progress(beacon, spawner)


## Signals for the places reachable next (only those not known yet).
func start_beacons(nodes: Array[MapNode]) -> void:
	stop_beacons()
	_pending.clear()
	for node: MapNode in nodes:
		if run_map == null or run_map.needs_beacon(node):
			_pending.append(node)
	if _pending.is_empty():
		return
	_beacon_timer = get_tree().create_timer(beacon_delay, false)
	_beacon_timer.timeout.connect(_spawn_beacons.bind(_beacon_timer))


## Beacons of these `kinds` for `nodes` right away (tests, sandbox).
func spawn_beacons_now(nodes: Array[MapNode], kinds: Array[BeaconKind.Type]) -> void:
	forced_kinds = kinds
	start_beacons(nodes)
	if _beacon_timer != null:
		_spawn_beacons(_beacon_timer)
	forced_kinds = []


func stop_beacons() -> void:
	_beacon_timer = null
	_pending.clear()
	for beacon: RouteBeacon in beacons:
		if is_instance_valid(beacon):
			beacon.queue_free()
	beacons.clear()
	_clear_indicators()


## Opens one portal per node and waits until the ship enters one.
func choose_portal(nodes: Array[MapNode], title: String = "") -> MapNode:
	clear_portals()
	if nodes.is_empty():
		return null
	var sides: Array[Edge] = get_sides(nodes)
	var counts: Dictionary = {}
	for i: int in nodes.size():
		var point: Vector2 = get_edge_point(sides[i], portal_inset, counts.get(sides[i], 0), 260.0)
		counts[sides[i]] = counts.get(sides[i], 0) + 1
		var portal: RoutePortal = PORTAL_SCRIPT.new() as RoutePortal
		if tunnel != null:
			# Every mouth at the far end, left to right as the ship flies.
			sides[i] = _get_edge(0)
			portal.radius = tunnel_mouth_radius
			var across: float = _get_tunnel_size().y / nodes.size() * (i - 0.5 * (nodes.size() - 1))
			point = arena.get_bounds().get_center() + heading * _get_tunnel_size().x * 0.5 \
					+ heading.rotated(PI * 0.5) * across
		portal.node = nodes[i]
		portal.target = player
		portal.revealed = run_map != null and run_map.is_revealed(nodes[i])
		portal.inward = get_inward(sides[i])
		portal.global_position = point
		portal.name = "Portal%d" % i
		add_child(portal)
		portal.entered.connect(_on_portal_entered)
		portals.append(portal)
		_add_indicator(portal, portal.get_color(), "Portal")
	var hint: String = "Salta por un portal" if nodes.size() == 1 else "Elige un portal"
	if tunnel != null:
		hint = "Sigue por el túnel" if nodes.size() == 1 else "El túnel se divide: elige tu destino"
	if title != "":
		hint = title
	if tunnel == null:
		hint += "\nMantén Shift para volar rápido"
	return await _wait_for_portal(hint)


## After a boss: opens the wormhole to `stage` in the middle of the arena and
## waits until the ship is in the next one. Returns `node`.
func choose_wormhole(node: MapNode, stage: int) -> MapNode:
	clear_portals()
	leave_tunnel()
	var portal := WormholePortal.new()
	portal.node = node
	portal.target = player
	portal.revealed = true
	portal.caption = "Etapa %d" % stage
	if backdrop != null:
		portal.preview = backdrop.make_next_preview(stage)
	portal.global_position = _wormhole_spot(portal.radius)
	portal.name = "Wormhole"
	add_child(portal)
	portal.entered.connect(_on_portal_entered)
	portals.append(portal)
	_add_indicator(portal, portal.get_color(), "Portal")
	Sfx.play(&"event_start_unstable_portal")
	return await _wait_for_portal("Un agujero de gusano se abre\nMantén Shift para volar rápido")


## The middle of the arena, or beside the ship when it is there already.
func _wormhole_spot(hole: float) -> Vector2:
	var center: Vector2 = arena.get_bounds().get_center() if arena != null else Vector2.ZERO
	if player == null or player.global_position.distance_to(center) > hole * 2.0:
		return center
	return player.global_position + heading * hole * 2.2


func _wait_for_portal(hint: String) -> MapNode:
	is_choosing = true
	if player != null and &"cruise_enabled" in player:
		player.set(&"cruise_enabled", true)
	if hud != null and hud.has_method(&"show_banner"):
		hud.call(&"show_banner", hint)
	var chosen: MapNode = await portal_entered
	is_choosing = false
	return chosen


## Jumps through the portal of `node` (tests, debug). False if none is open.
## Without `travel` the ship stays where it is (the old instant jump).
func choose(node: MapNode, travel: bool = false) -> bool:
	for portal: RoutePortal in portals:
		if portal.node == node:
			_on_portal_entered(portal, travel)
			return true
	return false


func clear_portals() -> void:
	for portal: RoutePortal in portals:
		if is_instance_valid(portal):
			portal.queue_free()
	portals.clear()
	_clear_indicators()


## Everything off (the ship died, the run ends).
func clear() -> void:
	stop_beacons()
	clear_portals()
	leave_tunnel()
	is_choosing = false


func _spawn_beacons(timer: SceneTreeTimer) -> void:
	if timer != _beacon_timer or _pending.is_empty():
		return
	var bounds: Rect2 = _beacon_area()
	if arena != null:
		_arena_anchor = arena.get_bounds().get_center()
	var taken: Array[Vector2] = []
	if player != null:
		taken.append(player.global_position)
	var kinds: Array[BeaconKind.Type] = _pick_kinds(_pending.size())
	for node: MapNode in _pending:
		var beacon: RouteBeacon = BEACON_SCRIPT.new() as RouteBeacon
		beacon.node = node
		beacon.kind = kinds[beacons.size()]
		beacon.target = player
		beacon.capture_time = capture_time / maxf(0.1, run_map.beacon_speed if run_map != null else 1.0)
		beacon.global_position = _free_spot(bounds, taken)
		taken.append(beacon.global_position)
		beacon.name = "Beacon%d" % beacons.size()
		add_child(beacon)
		beacon.captured.connect(_on_beacon_captured)
		beacons.append(beacon)
		BeaconEffects.prepare(beacon, spawner, rng)
		_add_indicator(beacon, beacon.get_color(), "Señal")
	_pending.clear()


func _beacon_area() -> Rect2:
	return arena.get_bounds().grow(-160.0) if arena != null else Rect2(-1000, -1000, 2000, 2000)


func _pick_kinds(count: int) -> Array[BeaconKind.Type]:
	var kinds: Array[BeaconKind.Type] = forced_kinds.slice(0, count)
	var state: Node = get_node_or_null(^"/root/GameState")
	var floor_number: int = int(state.get(&"floor_number")) if state != null else 0
	var chance: float = special_chance if floor_number >= special_from_floor else 0.0
	var has_boss: bool = spawner != null and spawner.current_wave != null and spawner.current_wave.has_boss()
	kinds.append_array(BeaconKind.roll(count - kinds.size(), chance, not has_boss, rng))
	return kinds


func _free_spot(bounds: Rect2, taken: Array[Vector2]) -> Vector2:
	var best: Vector2 = bounds.get_center()
	var best_gap: float = -1.0
	for attempt: int in 24:
		var point := Vector2(rng.randf_range(bounds.position.x, bounds.end.x),
				rng.randf_range(bounds.position.y, bounds.end.y))
		var gap: float = INF
		for other: Vector2 in taken:
			gap = minf(gap, point.distance_to(other))
		if gap >= beacon_spacing:
			return point
		if gap > best_gap:
			best = point
			best_gap = gap
	return best


func _on_beacon_captured(beacon: RouteBeacon) -> void:
	BeaconEffects.on_captured(beacon, spawner, player as Player, scrap)
	beacon_captured.emit(beacon.node)


func _on_portal_entered(portal: RoutePortal, travel: bool = true) -> void:
	if not is_choosing or is_traveling:
		return
	var node: MapNode = portal.node
	var gate: Vector2 = portal.global_position
	var inward: Vector2 = portal.inward
	var color_revealed: bool = portal.revealed
	Sfx.play(&"ui_click")
	if hud != null and hud.has_method(&"hide_banner"):
		hud.call(&"hide_banner")  # the hint is not for the trip
	var hole: WormholePortal = portal as WormholePortal
	if hole != null:
		portals.erase(hole)  # it stays for the trip
	clear_portals()
	if travel and travel_enabled and is_instance_valid(player) and arena != null:
		if hole != null:
			await _travel_wormhole(hole)
		else:
			await _travel(gate, inward, node, color_revealed)
		if not is_inside_tree():
			return
	else:
		if hole != null:
			hole.queue_free()
		if not stops_in_tunnel(node):
			leave_tunnel()
	portal_entered.emit(node)


## The trip to the next arena (see the header). The ship has no control and
## no physics meanwhile; it is moved by hand.
func _travel(gate: Vector2, inward: Vector2, node: MapNode, revealed: bool) -> void:
	is_traveling = true
	var out: Vector2 = -inward
	heading = out
	var body: CharacterBody2D = player as CharacterBody2D
	if body != null:
		body.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.rotation = out.angle()
	var ship_scale: Vector2 = player.scale
	# The gate stays on the old wall a moment while the ship dives in.
	var entry: RoutePortal = _add_gate(gate, inward, node, revealed, true)
	var dive: Tween = create_tween()
	dive.tween_property(player, ^"global_position", gate + out * 30.0, dive_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	dive.parallel().tween_property(player, ^"scale", ship_scale * 0.15, dive_time)
	await dive.finished
	player.visible = false
	if stops_in_tunnel(node):
		await _enter_tunnel(entry, ship_scale)
		return
	var old_tunnel: TunnelRoom = tunnel
	tunnel = null
	if travel_screen:
		_show_travel_screen(out, node, revealed)
	# The next arena opens past the gap, the way the gate faced.
	var bounds: Rect2 = arena.get_bounds()
	if _full_arena_size == Vector2.ZERO:
		_full_arena_size = arena.size
	var next_size: Vector2 = get_arena_size_for(node)
	var span: float = 0.5 * (absf(out.x) * (bounds.size.x + next_size.x) + absf(out.y) * (bounds.size.y + next_size.y))
	var center: Vector2 = bounds.get_center() + out * (span + travel_gap)
	center = (center / arena.grid_step).round() * arena.grid_step
	var next := Rect2(center - next_size * 0.5, next_size)
	var exit: Vector2
	if absf(out.x) > 0.5:
		exit = Vector2(next.end.x if out.x < 0.0 else next.position.x,
				clampf(gate.y, next.position.y + 200.0, next.end.y - 200.0))
	else:
		exit = Vector2(clampf(gate.x, next.position.x + 200.0, next.end.x - 200.0),
				next.end.y if out.y < 0.0 else next.position.y)
	if backdrop != null:
		backdrop.travel(center, tunnel_time + arrive_time)
	# The camera follows the (hidden) ship through the tunnel; the walls swap
	# halfway, when both are off screen, and the far gate opens ahead of it.
	# A one-element array: a lambda gets a copy of a plain local, and setting it there leaves
	# this one null (that leaked one gate per jump, redrawn every frame for the rest of the run).
	var exit_gates: Array[RoutePortal] = []
	var tunnel: Tween = create_tween()
	tunnel.tween_property(player, ^"global_position", exit, tunnel_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tunnel.parallel().tween_callback(func() -> void:
		arena.set_center(center)
		if arena.size != next_size:
			arena.set_size(next_size)
		if old_tunnel != null:
			_close_tunnel(old_tunnel)
		if is_instance_valid(entry):
			entry.queue_free()).set_delay(tunnel_time * 0.5)
	tunnel.parallel().tween_callback(func() -> void:
		exit_gates.append(_add_gate(exit, out, node, revealed))).set_delay(tunnel_time * 0.6)
	await tunnel.finished
	# Out of the far gate and into the new arena.
	if exit_gates.is_empty():
		exit_gates.append(_add_gate(exit, out, node, revealed))
	var exit_gate: RoutePortal = exit_gates[0]
	player.visible = true
	var arrive: Tween = create_tween()
	arrive.tween_property(player, ^"global_position", exit + out * arrive_depth, arrive_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	arrive.parallel().tween_property(player, ^"scale", ship_scale, arrive_time * 0.6)
	await arrive.finished
	player.scale = ship_scale
	player.set_physics_process(true)
	is_traveling = false
	var close: Tween = exit_gate.create_tween()
	close.tween_property(exit_gate, ^"modulate:a", 0.0, 0.6)
	close.tween_callback(exit_gate.queue_free)
	travel_finished.emit()


## The jump stops inside the tunnel: the arena is only its invisible walls there.
func _enter_tunnel(entry: RoutePortal, ship_scale: Vector2) -> void:
	if _full_arena_size == Vector2.ZERO:
		_full_arena_size = arena.size
	var room: TunnelRoom = tunnel
	if room == null:
		room = TunnelRoom.new()
		room.modulate.a = 0.0
		add_child(room)
		tunnel = room
	var size: Vector2 = _get_tunnel_size()
	var center: Vector2 = player.global_position + heading * size.x
	center = (center / arena.grid_step).round() * arena.grid_step
	room.direction = heading
	room.width = size.y
	room.global_position = center
	var start: Vector2 = center - heading * size.x * 0.2
	var enter: Tween = create_tween()
	enter.tween_property(room, ^"modulate:a", 1.0, tunnel_enter_time * 0.5)
	enter.parallel().tween_property(player, ^"global_position", start, tunnel_enter_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await enter.finished
	if is_instance_valid(entry):
		entry.queue_free()
	arena.visible = false
	arena.set_size(size.abs() if absf(heading.x) > 0.5 else Vector2(size.y, size.x))
	arena.set_center(center)
	player.visible = true
	if &"cruise_held" in player:
		player.set(&"cruise_held", true)
	var arrive: Tween = create_tween()
	arrive.tween_property(player, ^"scale", ship_scale, arrive_time * 0.6)
	await arrive.finished
	player.set_physics_process(true)
	is_traveling = false
	travel_finished.emit()


## Out of the tunnel without a jump (its place turned into a wave, or the run
## ends): the full arena opens around the ship.
func leave_tunnel() -> void:
	if tunnel == null:
		return
	_close_tunnel(tunnel)
	tunnel = null
	if _full_arena_size != Vector2.ZERO:
		arena.set_size(_full_arena_size)
	if backdrop != null:
		backdrop.travel(arena.global_position, arrive_time)


func _close_tunnel(room: TunnelRoom) -> void:
	arena.visible = true
	if is_instance_valid(player) and &"cruise_held" in player:
		player.set(&"cruise_held", false)
	var fade: Tween = room.create_tween()
	fade.tween_property(room, ^"modulate:a", 0.0, 0.25)
	fade.tween_callback(room.queue_free)


## Along and across the tunnel.
func _get_tunnel_size() -> Vector2:
	return tunnel_size_sideways if absf(heading.x) > 0.5 else tunnel_size_upright


## The ship spirals into the wormhole, its inside grows until it covers the
## screen, and when it dissolves the ship is in the next stage's arena.
func _travel_wormhole(hole: WormholePortal) -> void:
	is_traveling = true
	var body: CharacterBody2D = player as CharacterBody2D
	if body != null:
		body.velocity = Vector2.ZERO
	player.set_physics_process(false)
	var ship_scale: Vector2 = player.scale
	var offset: Vector2 = player.global_position - hole.global_position
	var fall: Tween = create_tween()
	fall.tween_method(func(k: float) -> void:
		player.global_position = hole.global_position + offset.rotated(k * TAU * 0.8) * (1.0 - k)
		player.rotation = offset.angle() + k * TAU * 0.8 + PI * 0.75
		player.scale = ship_scale * (1.0 - 0.9 * k), 0.0, 1.0, swallow_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(hole, ^"expand", 1.0, swallow_time * 0.7).set_delay(swallow_time * 0.5)
	await fall.finished
	# Behind the wormhole everything moves to the new arena.
	if _full_arena_size != Vector2.ZERO and arena.size != _full_arena_size:
		arena.set_size(_full_arena_size)
	var center: Vector2 = arena.get_bounds().get_center() + heading * (arena.size.x + travel_gap)
	arena.set_center(center)
	center = arena.global_position
	player.global_position = center
	player.rotation = heading.angle()
	hole.global_position = center
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null and camera.has_method(&"snap_to_target"):
		camera.call(&"snap_to_target")
	if backdrop != null:
		backdrop.travel(center, 0.05)
	var arrive: Tween = create_tween()
	arrive.tween_interval(0.1)
	arrive.tween_property(hole, ^"modulate:a", 0.0, dissolve_time)
	arrive.parallel().tween_property(player, ^"scale", ship_scale, dissolve_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await arrive.finished
	hole.queue_free()
	player.scale = ship_scale
	player.set_physics_process(true)
	is_traveling = false
	travel_finished.emit()


## The trip screen lasts the tunnel's own time: it hides the arena swap, adds no wait.
func _show_travel_screen(out: Vector2, node: MapNode, revealed: bool) -> void:
	var overlay := TravelOverlay.new()
	overlay.direction = out
	var state: Node = get_node_or_null(^"/root/GameState")
	overlay.floor_number = int(state.get(&"floor_number")) if state != null else 0
	if node.type == MapNode.Type.HOME:
		overlay.floor_number = 0
	elif node.type == MapNode.Type.ENDLESS:
		overlay.floor_number += 1
	overlay.destination = node.get_display_name() if revealed and node != null else ""
	add_child(overlay)
	overlay.play(tunnel_time)


## A gate that is only drawn (the ends of the tunnel).
func _add_gate(at: Vector2, inward: Vector2, node: MapNode, revealed: bool,
		open: bool = false) -> RoutePortal:
	var gate: RoutePortal = PORTAL_SCRIPT.new() as RoutePortal
	gate.decorative = true
	gate.start_open = open
	gate.node = node
	gate.revealed = revealed
	gate.inward = inward
	gate.global_position = at
	gate.name = "Gate"
	add_child(gate)
	return gate


func _add_indicator(target: Node2D, color: Color, label: String) -> void:
	if hud == null:
		return
	var indicator: OffscreenIndicator = INDICATOR_SCRIPT.new() as OffscreenIndicator
	indicator.target = target
	indicator.color = color
	indicator.label = label
	hud.add_child(indicator)
	_indicators.append(indicator)


func _clear_indicators() -> void:
	for indicator: Node in _indicators:
		if is_instance_valid(indicator):
			indicator.queue_free()
	_indicators.clear()


## Edge of each node's portal. One is always ahead (`heading`); with two, the
## other goes to the side its column says; three take ahead and both sides.
## Never the wall behind the ship, whatever the nodes.
func get_sides(nodes: Array[MapNode]) -> Array[Edge]:
	var turns: Array[int] = [-1, 0, 1]
	if nodes.size() == 1:
		turns = [0]
	elif nodes.size() == 2:
		turns = [-1, 0]
		var current: MapNode = run_map.map.get_current() if run_map != null and run_map.map != null else null
		if current != null and current.row == nodes[0].row - 1:
			var left: int = nodes[0].column - current.column
			var right: int = nodes[1].column - current.column
			# Left and right without a middle: either of the two is the one ahead.
			if left >= 0 or (right > 0 and rng.randf() < 0.5):
				turns = [0, 1]
	var sides: Array[Edge] = []
	for i: int in nodes.size():
		sides.append(_get_edge(turns[i % turns.size()]))
	return sides


## The edge `turn` quarter turns to the right of the ship's heading (0 = ahead).
func _get_edge(turn: int) -> Edge:
	var ahead: Edge = Edge.NORTH
	if absf(heading.x) > 0.5:
		ahead = Edge.EAST if heading.x > 0.0 else Edge.WEST
	elif heading.y > 0.0:
		ahead = Edge.SOUTH
	return posmod(ahead + turn, 4) as Edge


## Direction from the wall `side` into the arena.
static func get_inward(side: Edge) -> Vector2:
	match side:
		Edge.WEST:
			return Vector2.RIGHT
		Edge.EAST:
			return Vector2.LEFT
		Edge.SOUTH:
			return Vector2.UP
	return Vector2.DOWN


## A point `inset` px inside the arena edge `side`, at its middle; `slot`
## shifts extra points on the same edge by `gap`; `sideways` moves along it.
func get_edge_point(side: Edge, inset: float, slot: int = 0, gap: float = 220.0,
		sideways: float = 0.0) -> Vector2:
	var bounds: Rect2 = arena.get_bounds() if arena != null else Rect2(-1200, -1200, 2400, 2400)
	var center: Vector2 = bounds.get_center()
	var along: float = sideways + gap * float((slot + 1) / 2) * (1.0 if slot % 2 == 1 else -1.0)
	match side:
		Edge.WEST:
			return Vector2(bounds.position.x + inset, center.y + along)
		Edge.EAST:
			return Vector2(bounds.end.x - inset, center.y + along)
		Edge.SOUTH:
			return Vector2(center.x + along, bounds.end.y - inset)
	return Vector2(center.x + along, bounds.position.y + inset)
