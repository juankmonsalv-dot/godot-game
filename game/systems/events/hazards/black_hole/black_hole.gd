class_name BlackHole
extends FloorEvent
## Hazard: a black hole opens somewhere away from the ship and drifts slowly.
## It pulls the ship, every enemy and every bullet toward it (GravityField),
## stronger the closer they are. Enemies and bullets that fall in are gone;
## if the ship falls in, the run ends. Inside the red ring the pull is faster
## than the ship's engines: the point of no return. Enemies can be lured in.

## Seconds of warning before it starts pulling (it grows in).
@export var open_time: float = 2.5
## Pull speed at distance d = strength / d (pixels per second).
@export var strength: float = 48000.0
## Pull never faster than this.
@export var max_pull: float = 600.0
## Anything this close (plus its radius) is swallowed.
@export var kill_radius: float = 36.0
## Spawns at least this far from the ship and this far from the walls.
@export var min_player_distance: float = 650.0
@export var wall_margin: float = 320.0
## Slow wander so the safe spots keep changing.
@export var drift_speed: float = 35.0

const COLOR_RING := Color(0.75, 0.35, 1.0)
const COLOR_DANGER := Color(1.0, 0.25, 0.3)
## Distance of the off-screen arrow from the screen edge (pixels).
const EDGE_MARGIN: float = 40.0

var center: Vector2 = Vector2.ZERO
var is_pulling: bool = false

var _well_id: int = -1
var _drift_target: Vector2 = Vector2.ZERO
var _swirl: float = 0.0


func _on_event_start() -> void:
	center = _pick_center()
	_drift_target = context.random_point(wall_margin)
	global_position = center


func _on_event_process(delta: float) -> void:
	_swirl += delta
	if not is_pulling and elapsed >= open_time:
		is_pulling = true
		_well_id = GravityField.add_well(center, strength, max_pull, kill_radius)
	if is_pulling:
		if center.distance_to(_drift_target) < 20.0:
			_drift_target = context.random_point(wall_margin)
		center = center.move_toward(_drift_target, drift_speed * delta)
		global_position = center
		GravityField.update_well(_well_id, center, strength)
	queue_redraw()


## Radius where the pull beats the ship's top speed.
func get_no_return_radius() -> float:
	var speed: float = context.player.move_speed if is_instance_valid(context.player) else 320.0
	return strength / maxf(speed, 1.0)


func _on_event_stop() -> void:
	if _well_id >= 0:
		GravityField.remove_well(_well_id)
		_well_id = -1
	is_pulling = false


func _pick_center() -> Vector2:
	var player_position: Vector2 = context.arena_bounds.get_center()
	if is_instance_valid(context.player):
		player_position = context.player.global_position
	var best: Vector2 = context.random_point(wall_margin)
	for attempt: int in 16:
		var point: Vector2 = context.random_point(wall_margin)
		if point.distance_to(player_position) >= min_player_distance:
			return point
		if point.distance_to(player_position) > best.distance_to(player_position):
			best = point
	return best


func _draw() -> void:
	var grow: float = clampf(elapsed / maxf(open_time, 0.01), 0.0, 1.0)
	var r: float = kill_radius * grow
	if not is_pulling:
		# Warning: pulsing ring where it will open.
		var pulse: float = 0.5 + 0.5 * sin(_swirl * 12.0)
		draw_arc(Vector2.ZERO, kill_radius * 3.0, 0.0, TAU, 48, Color(COLOR_RING, 0.4 + 0.5 * pulse), 3.0)
	# Accretion disk: rotating arcs.
	for i: int in 3:
		var start: float = _swirl * (2.0 + float(i)) + float(i) * 2.1
		draw_arc(Vector2.ZERO, r * (1.5 + 0.45 * float(i)), start, start + 2.4, 24,
				Color(COLOR_RING, 0.8 - 0.2 * float(i)), 4.0 - float(i))
	draw_circle(Vector2.ZERO, r * 1.15, Color(COLOR_RING, 0.35))
	draw_circle(Vector2.ZERO, r, Color.BLACK)
	if is_pulling:
		# Point of no return.
		draw_arc(Vector2.ZERO, get_no_return_radius(), 0.0, TAU, 64, Color(COLOR_DANGER, 0.45), 2.0)
	_draw_edge_marker()


## Off screen: an arrow on the edge of the screen pointing at the hole.
func _draw_edge_marker() -> void:
	var camera: Camera2D = context.camera if context != null else null
	if not is_instance_valid(camera):
		return
	var view_center: Vector2 = camera.get_screen_center_position()
	var half: Vector2 = context.screen_size * 0.5 / camera.zoom - Vector2(EDGE_MARGIN, EDGE_MARGIN)
	var offset: Vector2 = center - view_center
	if absf(offset.x) <= half.x and absf(offset.y) <= half.y:
		return
	var scale_to_edge: float = minf(half.x / maxf(absf(offset.x), 0.001), half.y / maxf(absf(offset.y), 0.001))
	var tip: Vector2 = to_local(view_center + offset * scale_to_edge)
	var direction: Vector2 = offset.normalized()
	var side: Vector2 = direction.orthogonal() * 12.0
	var pulse: float = 0.6 + 0.4 * sin(_swirl * 6.0)
	draw_colored_polygon(PackedVector2Array([tip, tip - direction * 24.0 + side, tip - direction * 24.0 - side]),
			Color(COLOR_RING, pulse))
	draw_circle(tip - direction * 38.0, 9.0, Color.BLACK)
	draw_arc(tip - direction * 38.0, 11.0, 0.0, TAU, 20, Color(COLOR_RING, pulse), 2.0)
