class_name PlayerShield
extends Node2D
## Regenerating shield of the ship (Player.max_shield, given by items). Its
## points are spent before the hull and before one-off blocks (Escudo de
## energía). After Player.shield_recharge_delay seconds without a hit it comes
## back, one cell (Balance.HULL_UNIT points) every POINT_TIME. Drawn as one arc per cell around the ship
## plus a honeycomb that lights up when a hit lands.

const POINT_TIME: float = 1.5
const RADIUS: float = 40.0
const ARC_WIDTH: float = 3.5
## Gap between two arcs, in radians.
const ARC_GAP: float = 0.16
const FLASH_TIME: float = 0.35
const HEX_SIZE: float = 9.0
const SPIN_SPEED: float = 0.35
const COLOR: Color = Color(0.3, 0.75, 1.0)
const BROKEN_COLOR: Color = Color(1.0, 0.35, 0.4)

var player: Player
var points: int = 0
var capacity: int = 0

## Seconds left before recharging, then progress (0-1) of the next cell.
var _wait: float = 0.0
var _progress: float = 0.0
var _flash: float = 0.0
var _flash_color: Color = COLOR
var _spin: float = 0.0
var _hexes: Array[PackedVector2Array] = []


func _ready() -> void:
	z_index = 1
	# The ship turns with the mouse; the shield does not.
	top_level = true
	_build_hexes()
	_follow()


## New maximum. Points gained by an item come already charged.
func set_capacity(value: int) -> void:
	if value == capacity:
		return
	points = clampi(points + maxi(0, value - capacity), 0, value)
	capacity = value
	_changed()


func is_full() -> bool:
	return capacity > 0 and points >= capacity


## Spends points on a hit and returns the damage left for the hull.
func absorb(amount: int) -> int:
	# Any hit, absorbed or not, restarts the wait.
	_wait = player.shield_recharge_delay
	_progress = 0.0
	if points <= 0:
		return amount
	var absorbed: int = mini(points, amount)
	points -= absorbed
	_flash = FLASH_TIME
	_flash_color = COLOR if points > 0 else BROKEN_COLOR
	_changed()
	if points == 0:
		Sfx.play(&"shield_break")
		NeonFx.ring(player.global_position, BROKEN_COLOR, RADIUS * 2.2)
		player.shield_broken.emit()
	return amount - absorbed


## Shortens the wait by `seconds` (items).
func hurry(seconds: float) -> void:
	_wait = maxf(0.0, _wait - seconds)


func _physics_process(delta: float) -> void:
	_follow()
	_spin = wrapf(_spin + SPIN_SPEED * delta, 0.0, TAU)
	_flash = maxf(0.0, _flash - delta)
	if points < capacity and not player.is_dead:
		if _wait > 0.0:
			_wait -= delta
		else:
			_progress += delta / POINT_TIME
			if _progress >= 1.0:
				_progress = 0.0
				points = mini(capacity, points + Balance.HULL_UNIT)
				Sfx.play(&"shield_recharge", 0.0, 1.0 + 0.12 * (ceili(_cells(points)) - 1))
				_changed()
	queue_redraw()


func _follow() -> void:
	if is_instance_valid(player):
		global_position = player.global_position
		visible = player.visible


func _changed() -> void:
	player.shield_changed.emit(points, capacity)


func _draw() -> void:
	if capacity <= 0:
		return
	var cells: int = ceili(_cells(capacity))
	var charged: int = ceili(_cells(points))
	var span: float = TAU / cells
	var gap: float = ARC_GAP if cells > 1 else 0.0
	for i: int in cells:
		var from: float = _spin + span * i + gap * 0.5
		var to: float = from + span - gap
		draw_arc(Vector2.ZERO, RADIUS, from, to, 24, Color(COLOR, 0.12), ARC_WIDTH)
		if i < charged:
			draw_arc(Vector2.ZERO, RADIUS, from, to, 24, Color(COLOR, 0.22), ARC_WIDTH * 3.0)
			draw_arc(Vector2.ZERO, RADIUS, from, to, 24, COLOR, ARC_WIDTH)
			draw_arc(Vector2.ZERO, RADIUS - 1.0, from, to, 24, Color(0.85, 0.97, 1.0), 1.2)
		elif i == charged and _progress > 0.0:
			draw_arc(Vector2.ZERO, RADIUS, from, lerpf(from, to, _progress), 24, Color(COLOR, 0.6), ARC_WIDTH)
	if points > 0:
		draw_circle(Vector2.ZERO, RADIUS, Color(COLOR, 0.06))
	if _flash > 0.0:
		var strength: float = _flash / FLASH_TIME
		draw_circle(Vector2.ZERO, RADIUS, Color(_flash_color, 0.18 * strength))
		for hex: PackedVector2Array in _hexes:
			draw_polyline(hex, Color(_flash_color, 0.75 * strength), 1.4)


static func _cells(amount: int) -> float:
	return float(amount) / float(Balance.HULL_UNIT)


## Honeycomb cells that fit inside the shield.
func _build_hexes() -> void:
	var step := Vector2(HEX_SIZE * 1.5, HEX_SIZE * sqrt(3.0))
	for column: int in range(-4, 5):
		for row: int in range(-4, 5):
			var center := Vector2(column * step.x, (row + 0.5 * absi(column % 2)) * step.y)
			if center.length() > RADIUS - HEX_SIZE * 0.8:
				continue
			var hex := PackedVector2Array()
			for corner: int in 7:
				hex.append(center + Vector2.from_angle(TAU * corner / 6.0) * HEX_SIZE * 0.92)
			_hexes.append(hex)
