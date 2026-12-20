class_name ChaseScroll
extends Node2D
## Chase event: the camera locks on the current screen and the world "flies"
## past at a steady speed in one direction (grid, speed streaks and the space
## backdrop slide backwards), like a classic side-scrolling shooter. Nothing
## really moves: the ship keeps its normal speed and stays on screen, squads
## come in from the front and stay on screen too (Juan, 2026-12-20: enemies
## fell behind when the camera really travelled).
## While it runs the arena is switched off and shrunk to the screen, so the
## route signals (beacons) appear where the ship can reach them.
## start(...) / stop(); on stop the arena comes back, full size, around the ship.

@export var scroll_speed: float = 150.0
## The ship stays this far inside the screen edges.
@export var edge_margin: float = 40.0
## Seconds between updates of where turrets and dashers may move.
@export var enemy_bounds_interval: float = 0.25
## Enemies farther than this outside the play zone are pulled back to its
## edge, so none is left off screen and the wave can always be cleared.
@export var straggler_margin: float = 160.0
@export var grid_step: float = 80.0
@export var grid_color: Color = Color(0.25, 0.4, 0.9, 0.25)
@export var streak_color: Color = Color(0.5, 0.85, 1.0, 0.35)

const STREAK_COUNT: int = 24

var is_active: bool = false
var direction: Vector2 = Vector2.RIGHT

var _ship: Node2D
var _camera: RunCamera
var _arena: Arena
var _spawner: WaveSpawner
var _enemy_bounds_left: float = 0.0
var _streaks: PackedVector3Array = PackedVector3Array()
## How far the world has "flown" past (world px); drives the floor and the streaks.
var _travel: Vector2 = Vector2.ZERO
## The screen while the chase runs (the camera does not move).
var _view: Rect2 = Rect2()
var _saved_arena_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	# After the ship and the camera have moved this frame.
	process_physics_priority = 100
	z_index = -10
	set_physics_process(false)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i: int in STREAK_COUNT:
		# x, y in 0..1 of the view, z = length factor.
		_streaks.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.4, 1.0)))


func start(ship: Node2D, camera: RunCamera, arena: Arena, spawner: WaveSpawner,
		scroll_direction: Vector2) -> void:
	_ship = ship
	_camera = camera
	_arena = arena
	_spawner = spawner
	direction = scroll_direction.normalized() if scroll_direction != Vector2.ZERO else Vector2.RIGHT
	is_active = true
	_travel = Vector2.ZERO
	# A zero-speed scroll locks the camera where it looks now.
	_camera.start_scroll(Vector2.ZERO)
	_view = _camera.get_view_rect()
	_saved_arena_size = _arena.size
	_arena.set_active(false)
	_arena.set_center(_view.get_center())
	_arena.set_size(_view.size)
	_enemy_bounds_left = 0.0
	set_physics_process(true)
	_update_spawn_bounds()


## The arena comes back around the ship and the camera follows it again.
func stop() -> void:
	if not is_active:
		return
	is_active = false
	set_physics_process(false)
	_camera.stop_scroll()
	PixelBackdrop.drift = Vector2.ZERO
	if _saved_arena_size != Vector2.ZERO:
		_arena.set_size(_saved_arena_size)
	_arena.set_center(_ship.global_position)
	_arena.set_active(true)
	_set_enemy_bounds(_spawner.spawn_bounds)
	queue_redraw()


## Where squads may appear: the front half of the screen and a stretch ahead
## of it (global coordinates); they fly in and stay on screen.
func get_front_bounds() -> Rect2:
	var view: Rect2 = _view
	var ahead: Vector2 = direction * view.size * 0.6
	var front := Rect2(view.position + ahead, view.size)
	return front.merge(Rect2(view.get_center(), Vector2.ZERO)).grow(-24.0)


func _physics_process(delta: float) -> void:
	_travel += direction * scroll_speed * delta
	PixelBackdrop.drift = _travel
	var view: Rect2 = _view.grow(-edge_margin)
	if is_instance_valid(_ship):
		_ship.global_position = _ship.global_position.clamp(view.position, view.end)
	_update_spawn_bounds()
	_enemy_bounds_left -= delta
	if _enemy_bounds_left <= 0.0:
		_enemy_bounds_left = enemy_bounds_interval
		# The camera does not move: everything has to fight inside the screen.
		var zone: Rect2 = _view.grow(-30.0)
		_set_enemy_bounds(zone)
		_pull_stragglers(zone)
	queue_redraw()


func _update_spawn_bounds() -> void:
	_spawner.spawn_bounds = get_front_bounds()


## Enemies that wandered off (chasers, dashers, knock-backs) come back to the
## edge of `zone`: nothing can hide off screen and stall the wave.
func _pull_stragglers(zone: Rect2) -> void:
	var allowed: Rect2 = zone.grow(straggler_margin)
	for enemy: Enemy in _spawner.get_active_enemies():
		if is_instance_valid(enemy) and not allowed.has_point(enemy.global_position):
			enemy.global_position = enemy.global_position.clamp(zone.position, zone.end)


func _set_enemy_bounds(bounds: Rect2) -> void:
	for enemy: Enemy in _spawner.get_active_enemies():
		enemy.move_bounds = bounds


func _exit_tree() -> void:
	if is_active:
		PixelBackdrop.drift = Vector2.ZERO


func _draw() -> void:
	if not is_active:
		return
	var view: Rect2 = _view.grow(grid_step)
	# The floor lines slide backwards as the world flies past.
	var shift := Vector2(fposmod(_travel.x, grid_step), fposmod(_travel.y, grid_step))
	var start_x: float = floorf(view.position.x / grid_step) * grid_step - shift.x
	var start_y: float = floorf(view.position.y / grid_step) * grid_step - shift.y
	var x: float = start_x
	while x <= view.end.x:
		draw_line(to_local(Vector2(x, view.position.y)), to_local(Vector2(x, view.end.y)), grid_color, 2.0)
		x += grid_step
	var y: float = start_y
	while y <= view.end.y:
		draw_line(to_local(Vector2(view.position.x, y)), to_local(Vector2(view.end.x, y)), grid_color, 2.0)
		y += grid_step
	# Speed streaks flowing backwards past the ship.
	var screen: Rect2 = _view
	for streak: Vector3 in _streaks:
		var length: float = 160.0 * streak.z
		var offset := Vector2(fposmod(streak.x * screen.size.x - _travel.x * streak.z * 1.5, screen.size.x),
				fposmod(streak.y * screen.size.y - _travel.y * streak.z * 1.5, screen.size.y))
		var head: Vector2 = screen.position + offset
		draw_line(to_local(head), to_local(head - direction * length), streak_color, 2.0)
