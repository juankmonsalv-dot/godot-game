class_name Merchant
extends Area2D
## Wandering merchant: a neutral ship that flies in, parks and sells items.
## Collision: layer 2 (enemies) so player bullets really hit it, mask 0.
## It is in the "neutral" group: homing bullets, drones and chain lightning
## never pick it as a target, so only the player's own aim can hit it.
## It forgives a couple of stray shots; after `patience` hits it is offended:
## it closes the shop and leaves.

signal arrived()
signal warned(hits_left: int)
signal offended()
signal left()

enum State { ARRIVING, OPEN, LEAVING, GONE }

const ENEMY_LAYER: int = 1 << 1
const NEUTRAL_GROUP: StringName = &"neutral"
## Hits closer together than this count once (a laser hits every frame).
const HIT_GRACE: float = 0.4
const FLASH_TIME: float = 0.15
const COLOR := Color(0.75, 0.55, 1.0)
const ANGRY_COLOR := Color(1.0, 0.35, 0.3)

@export var radius: float = 40.0
@export var speed: float = 380.0
## Hits it takes before it is offended (the first ones are warnings).
@export var patience: int = 3

var state: State = State.GONE
var hits_taken: int = 0
var is_offended: bool = false

var _destination: Vector2 = Vector2.ZERO
var _grace_left: float = 0.0
var _flash: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group(NEUTRAL_GROUP)
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	monitoring = false
	var shape := CircleShape2D.new()
	shape.radius = radius
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)


## Flies from `from` to `to` (global) and opens the shop there.
func arrive(from: Vector2, to: Vector2) -> void:
	global_position = from
	_destination = to
	state = State.ARRIVING
	hits_taken = 0
	is_offended = false
	show()


## Closes the shop and flies to `exit_point` (global), then emits left.
func leave(exit_point: Vector2) -> void:
	if state == State.LEAVING or state == State.GONE:
		return
	_destination = exit_point
	state = State.LEAVING


func take_damage(amount: float) -> void:
	if amount <= 0.0 or is_offended or state == State.GONE or _grace_left > 0.0:
		return
	_grace_left = HIT_GRACE
	_flash = FLASH_TIME
	hits_taken += 1
	if hits_taken >= patience:
		is_offended = true
		offended.emit()
	else:
		warned.emit(patience - hits_taken)


func _process(delta: float) -> void:
	_time += delta
	_grace_left -= delta
	_flash = maxf(0.0, _flash - delta)
	match state:
		State.ARRIVING:
			if _move_toward_destination(delta, 1.0):
				state = State.OPEN
				arrived.emit()
		State.LEAVING:
			if _move_toward_destination(delta, 1.6):
				state = State.GONE
				hide()
				set_deferred(&"collision_layer", 0)
				left.emit()
	queue_redraw()


## Returns true when it reaches the destination.
func _move_toward_destination(delta: float, speed_factor: float) -> bool:
	var to_destination: Vector2 = _destination - global_position
	var step: float = speed * speed_factor * delta
	if to_destination.length() <= step:
		global_position = _destination
		return true
	global_position += to_destination.normalized() * step
	rotation = to_destination.angle()
	return false


func _draw() -> void:
	var color: Color = ANGRY_COLOR if is_offended else COLOR
	if _flash > 0.0:
		color = Color.WHITE
	var r: float = radius
	var glow: Color = color
	glow.a = 0.15
	draw_circle(Vector2.ZERO, r * 1.6, glow)
	# Wide cargo hull (pixel art) with a cockpit and two lanterns.
	var ship: Dictionary = PixelDesigns.simple_ship(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.4, 0.7),
			Vector2(-1.0, 0.7), Vector2(-0.7, 0.0), Vector2(-1.0, -0.7), Vector2(0.4, -0.7)]), color, [[Vector2(0.35, 0.0), 0.22]],
			[PackedVector2Array([Vector2(-0.2, 0.55), Vector2(-0.8, 0.55), Vector2(-0.8, 0.85), Vector2(-0.2, 0.85)]),
			PackedVector2Array([Vector2(-0.2, -0.55), Vector2(-0.8, -0.55), Vector2(-0.8, -0.85), Vector2(-0.2, -0.85)])])
	PixelShipArt.get_custom("merchant|" + color.to_html(), ship, r * float(ship.span), PixelArt.NEUTRAL_EDGE) \
			.draw_at(self, Vector2.ZERO, 0.0, Color(2.4, 2.4, 2.4) if _flash > 0.0 else Color.WHITE)
	var lantern: float = 0.5 + 0.5 * sin(_time * 4.0)
	draw_circle(Vector2(-r * 0.6, r * 0.7), 5.0, Color(1.0, 0.85, 0.3, lantern))
	draw_circle(Vector2(-r * 0.6, -r * 0.7), 5.0, Color(1.0, 0.85, 0.3, 1.0 - lantern))
