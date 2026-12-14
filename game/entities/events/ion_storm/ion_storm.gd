class_name IonStorm
extends Node2D
## Ion storm (darkness event): the ship's sensors go dark. Only a circle of
## light around the ship is visible; enemies light up for a moment where they
## shoot, and their bullets glow above the dark. The light flickers now and
## then. One rectangle with a shader over the camera view, nothing per enemy.
## start(ship, camera, projectile_pool) / stop().

const SHADER: Shader = preload("res://entities/events/ion_storm/ion_storm.gdshader")
## Drawn above everything in the world; enemy bullets go one step above.
const DARK_Z: int = 2000
const BULLET_Z: int = DARK_Z + 1

@export var light_radius: float = 260.0
@export_range(0.0, 1.0) var darkness: float = 0.94
## Seconds the dark takes to fall in and to lift.
@export var fade_time: float = 1.2
## Average seconds between light flickers.
@export var flicker_interval: float = 4.0

var is_active: bool = false

var _ship: Node2D
var _camera: Camera2D
var _pool: EnemyProjectilePool
var _material := ShaderMaterial.new()
var _strength: float = 0.0
var _flicker_left: float = 0.0
var _next_flicker: float = 0.0
var _old_pool_z: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_material.shader = SHADER
	material = _material
	z_index = DARK_Z
	z_as_relative = false
	_rng.randomize()
	hide()
	set_process(false)


func start(ship: Node2D, camera: Camera2D, projectile_pool: EnemyProjectilePool) -> void:
	_ship = ship
	_camera = camera
	_pool = projectile_pool
	if _pool != null:
		_old_pool_z = _pool.z_index
		_pool.z_index = BULLET_Z
		_pool.z_as_relative = false
		_pool.track_recent_shots = true
	is_active = true
	_next_flicker = _rng.randf_range(flicker_interval * 0.5, flicker_interval * 1.5)
	show()
	set_process(true)


## Lifts the dark: fades out, then hides. With `immediate` it is gone now
## and the enemy bullets are restored at once (the node is about to be freed).
func stop(immediate: bool = false) -> void:
	is_active = false
	if immediate:
		_strength = 0.0
		_restore_pool()
		hide()
		set_process(false)


## Current light strength 0..1 (tests).
func get_strength() -> float:
	return _strength


func _process(delta: float) -> void:
	var goal: float = 1.0 if is_active else 0.0
	_strength = move_toward(_strength, goal, delta / maxf(0.01, fade_time))
	if not is_active and _strength <= 0.0:
		_restore_pool()
		hide()
		set_process(false)
		return
	_next_flicker -= delta
	if _next_flicker <= 0.0:
		_flicker_left = _rng.randf_range(0.15, 0.4)
		_next_flicker = _rng.randf_range(flicker_interval * 0.5, flicker_interval * 1.5)
	_flicker_left = maxf(0.0, _flicker_left - delta)
	var radius: float = light_radius
	if _flicker_left > 0.0:
		radius *= _rng.randf_range(0.45, 0.8)
	if is_instance_valid(_camera):
		global_position = _camera.get_screen_center_position()
	var center: Vector2 = _ship.global_position if is_instance_valid(_ship) else global_position
	_material.set_shader_parameter(&"light_center", center)
	_material.set_shader_parameter(&"light_radius", radius)
	_material.set_shader_parameter(&"darkness", darkness * _strength)
	_material.set_shader_parameter(&"time_now", Time.get_ticks_msec() * 0.001)
	if _pool != null:
		_material.set_shader_parameter(&"shots", _pool.recent_shots)
	queue_redraw()


func _draw() -> void:
	# A bit bigger than the view so a fast camera never shows an edge.
	var view: Vector2 = get_viewport_rect().size
	if is_instance_valid(_camera):
		view /= _camera.zoom
	draw_rect(Rect2(-view * 0.75, view * 1.5), Color.WHITE)


func _restore_pool() -> void:
	if _pool != null and is_instance_valid(_pool):
		_pool.z_index = _old_pool_z
		_pool.z_as_relative = true
		_pool.track_recent_shots = false
	_pool = null
