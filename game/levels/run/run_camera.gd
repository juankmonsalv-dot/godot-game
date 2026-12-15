class_name RunCamera
extends Camera2D
## Run camera. Not a child of the ship: it follows `target` on its own, leans
## a little toward the mouse so the player sees further where they aim, and
## can switch to scrolling (the chase event), where it moves at a steady speed
## and the ship has to keep up. get_view_rect() = what is on screen now.

@export var target: Node2D
## How fast the camera catches up with the ship (higher = tighter).
@export var follow_speed: float = 8.0
## Fraction of the ship-to-mouse distance the camera leans toward.
@export_range(0.0, 1.0) var look_ahead: float = 0.2
## Furthest the camera leans away from the ship.
@export var max_look_ahead: float = 220.0

var is_scrolling: bool = false
var scroll_velocity: Vector2 = Vector2.ZERO

var _anchor: Vector2 = Vector2.ZERO


func _ready() -> void:
	zoom = Vector2.ONE * PixelArt.CAMERA_ZOOM  # 1 sprite texel = 1 screen pixel at 1080p
	top_level = true
	ignore_rotation = true
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	snap_to_target()


## Jumps straight to the ship (new floor, teleports, tests).
func snap_to_target() -> void:
	if is_instance_valid(target):
		_anchor = target.global_position
	global_position = _anchor
	reset_smoothing()


## Starts scrolling from the current view at `velocity` pixels per second.
func start_scroll(velocity: Vector2) -> void:
	is_scrolling = true
	scroll_velocity = velocity
	_anchor = get_screen_center_position()


## Back to following the ship (smoothly).
func stop_scroll() -> void:
	is_scrolling = false
	scroll_velocity = Vector2.ZERO


## The world rectangle on screen now, in global coordinates.
func get_view_rect() -> Rect2:
	var view_size: Vector2 = get_viewport_rect().size / zoom
	return Rect2(get_screen_center_position() - view_size * 0.5, view_size)


func _physics_process(delta: float) -> void:
	if is_scrolling:
		_anchor += scroll_velocity * delta
		global_position = _anchor
		return
	if not is_instance_valid(target):
		return
	var goal: Vector2 = target.global_position
	if look_ahead > 0.0:
		# Screen offset of the mouse from the middle: no feedback loop with
		# the camera's own movement.
		var viewport: Viewport = get_viewport()
		var from_middle: Vector2 = viewport.get_mouse_position() - viewport.get_visible_rect().size * 0.5
		var lean: Vector2 = from_middle / zoom * look_ahead
		goal += lean.limit_length(max_look_ahead)
	# Frame-rate independent ease toward the goal.
	_anchor = _anchor.lerp(goal, 1.0 - exp(-follow_speed * delta))
	global_position = _anchor
