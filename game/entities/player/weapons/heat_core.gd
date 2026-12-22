class_name HeatCore
extends Node2D
## Reactor (ShipData.attachments): holding the trigger heats the ship. Heat
## raises the fire rate (Player.fire_rate_factor); at the top the weapons lock
## until it cools down. vent() (HeatPurgeAbility) empties it at once.
## Draws the heat bar under the ship and lights the reactors of the hull.

signal overheated()

const BAR_SIZE: Vector2 = Vector2(44.0, 5.0)
const BAR_OFFSET: Vector2 = Vector2(-22.0, 28.0)
## From here the bar blinks and the warning sounds.
const WARNING: float = 0.8
const COLD: Color = Color(1.0, 0.6, 0.25)
const HOT: Color = Color(1.0, 0.2, 0.1)
const LOCKED: Color = Color(0.5, 0.55, 0.7)
## Windows of the reactors on the twin_core sprite (ship space, radius 14).
const WINDOWS: Array[Rect2] = [Rect2(-5.0, -10.0, 7.5, 3.0), Rect2(-5.0, 7.0, 7.5, 3.0)]

## Seconds of fire from cold to locked.
@export var seconds_to_overheat: float = 5.0
## Seconds without firing from full to cold, after cool_delay.
@export var seconds_to_cool: float = 2.5
@export var cool_delay: float = 0.4
@export var lock_seconds: float = 1.5
## Fire rate at full heat (the cold ship is 1).
@export var max_fire_rate: float = 2.7

var heat: float = 0.0

var _player: Player
var _idle: float = 0.0
var _lock_left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	z_index = 1


func _exit_tree() -> void:
	if _player != null:
		_player.weapon_locked = false
		_player.fire_rate_factor = 1.0


func is_overheated() -> bool:
	return _lock_left > 0.0


## Empties the heat, unlocks the weapons and returns how hot it was (0-1).
func vent() -> float:
	var vented: float = heat
	heat = 0.0
	_lock_left = 0.0
	_apply()
	return vented


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_time += delta
	if _lock_left > 0.0:
		_lock_left -= delta
		heat = maxf(0.0, _lock_left / lock_seconds)
	elif Input.is_action_pressed(Player.ACTION_SHOOT):
		_idle = 0.0
		var before: float = heat
		heat = minf(1.0, heat + delta / seconds_to_overheat)
		if before < WARNING and heat >= WARNING:
			Sfx.play(&"reactor_warning")
		if heat >= 1.0:
			_lock_left = lock_seconds
			Sfx.play(&"reactor_overheat")
			overheated.emit()
	else:
		_idle += delta
		if _idle >= cool_delay:
			heat = maxf(0.0, heat - delta / seconds_to_cool)
	_apply()
	queue_redraw()


func _apply() -> void:
	if _player == null:
		return
	_player.weapon_locked = _lock_left > 0.0
	_player.fire_rate_factor = 1.0 if _lock_left > 0.0 else lerpf(1.0, max_fire_rate, heat)


func _draw() -> void:
	var color: Color = LOCKED if is_overheated() else COLD.lerp(HOT, heat)
	if heat > 0.02:
		for window: Rect2 in WINDOWS:
			draw_rect(window, Color(color * (1.0 + heat * 1.5), heat * 0.85))
	# The bar stays level under the ship while the ship turns.
	draw_set_transform(Vector2.ZERO, -global_rotation)
	draw_rect(Rect2(BAR_OFFSET - Vector2.ONE, BAR_SIZE + Vector2.ONE * 2.0), Color(0.03, 0.03, 0.08, 0.8))
	var blink: bool = heat >= WARNING and not is_overheated() and fmod(_time, 0.2) < 0.1
	draw_rect(Rect2(BAR_OFFSET, Vector2(BAR_SIZE.x * heat, BAR_SIZE.y)), Color.WHITE if blink else color)
	draw_set_transform(Vector2.ZERO)
