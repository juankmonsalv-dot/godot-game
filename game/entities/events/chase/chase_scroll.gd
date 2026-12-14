class_name ChaseScroll
extends Node2D
## Chase event: the arena switches off and the camera flies at a steady speed
## in one direction, like a classic side-scrolling shooter. The ship can move
## anywhere on screen but cannot fall behind or get ahead of it; squads appear
## in front. Draws its own endless floor grid around the camera.
## start(...) / stop(); on stop the arena comes back centered on the ship.

@export var scroll_speed: float = 150.0
## The ship stays this far inside the screen edges.
@export var edge_margin: float = 40.0
## Seconds between updates of where turrets and dashers may move.
@export var enemy_bounds_interval: float = 0.25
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
	_arena.set_active(false)
	_camera.start_scroll(direction * scroll_speed)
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
	_arena.set_center(_ship.global_position)
	_arena.set_active(true)
	_set_enemy_bounds(_spawner.spawn_bounds)
	queue_redraw()


## Where squads may appear now: the front half of the screen and a stretch
## ahead of it (global coordinates).
func get_front_bounds() -> Rect2:
	var view: Rect2 = _camera.get_view_rect()
	var ahead: Vector2 = direction * view.size * 0.6
	var front := Rect2(view.position + ahead, view.size)
	return front.merge(Rect2(view.get_center(), Vector2.ZERO)).grow(-24.0)


func _physics_process(delta: float) -> void:
	var view: Rect2 = _camera.get_view_rect().grow(-edge_margin)
	if is_instance_valid(_ship):
		_ship.global_position = _ship.global_position.clamp(view.position, view.end)
	_update_spawn_bounds()
	_enemy_bounds_left -= delta
	if _enemy_bounds_left <= 0.0:
		_enemy_bounds_left = enemy_bounds_interval
		# A little bigger than the screen so turrets slide in from the front.
		_set_enemy_bounds(_camera.get_view_rect().grow(-30.0).merge(get_front_bounds()))
	queue_redraw()


func _update_spawn_bounds() -> void:
	_spawner.spawn_bounds = get_front_bounds()


func _set_enemy_bounds(bounds: Rect2) -> void:
	for enemy: Enemy in _spawner.get_active_enemies():
		enemy.move_bounds = bounds


func _draw() -> void:
	if not is_active:
		return
	var view: Rect2 = _camera.get_view_rect().grow(grid_step)
	var start_x: float = floorf(view.position.x / grid_step) * grid_step
	var start_y: float = floorf(view.position.y / grid_step) * grid_step
	var x: float = start_x
	while x <= view.end.x:
		draw_line(to_local(Vector2(x, view.position.y)), to_local(Vector2(x, view.end.y)), grid_color, 2.0)
		x += grid_step
	var y: float = start_y
	while y <= view.end.y:
		draw_line(to_local(Vector2(view.position.x, y)), to_local(Vector2(view.end.x, y)), grid_color, 2.0)
		y += grid_step
	# Speed streaks flowing backwards past the ship.
	var screen: Rect2 = _camera.get_view_rect()
	var travel: Vector2 = _camera.get_screen_center_position()
	for streak: Vector3 in _streaks:
		var length: float = 160.0 * streak.z
		var offset := Vector2(fposmod(streak.x * screen.size.x - travel.x * streak.z * 0.5, screen.size.x),
				fposmod(streak.y * screen.size.y - travel.y * streak.z * 0.5, screen.size.y))
		var head: Vector2 = screen.position + offset
		draw_line(to_local(head), to_local(head - direction * length), streak_color, 2.0)
