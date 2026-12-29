class_name CoreThief
extends EventTarget
## Ship that steals the core: flies to it, hooks it for a moment and then pulls.
## It never attacks. The event moves the core; the thief only keeps its place.

signal hooked(thief: CoreThief)

enum State { APPROACH, HOOKING, PULLING }

const SPRITE: Texture2D = preload("res://assets/textures/events/core_thief.png")
const COLOR := Color(1.0, 0.35, 0.82)
## Distance from the core while hooked.
const TOW_DISTANCE: float = 104.0
const PLACE_SPEED: float = 260.0

var core: DefenseCore
var state: State = State.APPROACH
var speed: float = 230.0
var hook_time: float = 1.5
## Angle from the core where it holds on; the event fans the thieves out.
var tow_angle: float = 0.0

var _hook_left: float = 0.0


func _ready() -> void:
	texture = SPRITE
	radius = 22.0
	bar_offset = -36.0
	super()


func _process(delta: float) -> void:
	super(delta)
	if is_destroyed or not is_instance_valid(core):
		return
	match state:
		State.APPROACH:
			rotation = global_position.angle_to_point(core.global_position)
			var spot: Vector2 = _tow_spot()
			global_position = global_position.move_toward(spot, speed * delta)
			if global_position.is_equal_approx(spot):
				state = State.HOOKING
				_hook_left = hook_time
		State.HOOKING:
			_hold(delta)
			_hook_left -= delta
			if _hook_left <= 0.0:
				state = State.PULLING
				hooked.emit(self)
		State.PULLING:
			_hold(delta)
	queue_redraw()


func _tow_spot() -> Vector2:
	return core.global_position + Vector2.from_angle(tow_angle) * TOW_DISTANCE


## Slides to its place around the core, claws towards it.
func _hold(delta: float) -> void:
	global_position = global_position.move_toward(_tow_spot(), PLACE_SPEED * delta)
	rotation = lerp_angle(rotation, core.global_position.angle_to_point(global_position), minf(1.0, 10.0 * delta))


func _draw() -> void:
	if state != State.APPROACH and not is_destroyed and is_instance_valid(core):
		# The cable stretches while it hooks and is solid when it pulls.
		var from: Vector2 = Vector2(-14.0, 0.0)
		var reach: float = 1.0 - _hook_left / hook_time if state == State.HOOKING else 1.0
		var to_core: Vector2 = to_local(core.global_position)
		var to: Vector2 = from.lerp(to_core - to_core.normalized() * DefenseCore.RADIUS * 0.8, reach)
		draw_line(from, to, Color(COLOR, 0.3), 7.0)
		draw_line(from, to, COLOR if state == State.PULLING else Color(COLOR, 0.7), 2.0)
	# Mark: a thief must stand out from the wave.
	draw_arc(Vector2.ZERO, 32.0, 0.0, TAU, 28, Color(COLOR, 0.45), 1.5)
	super()
