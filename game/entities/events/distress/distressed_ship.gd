class_name DistressedShip
extends StaticBody2D
## Damaged friendly ship for "Nave en apuros". The player rescues it by
## staying close (inside link_radius) until the tow link charges up, while
## enemies keep attacking. Collision: layer 1 (like the ship), so enemy
## contacts and enemy bullets hurt it; player bullets ignore it.

signal health_changed(health: int, max_health: int)
signal rescue_progress_changed(progress: float)
signal rescued()
signal destroyed()

const PLAYER_LAYER: int = 1
const FLASH_TIME: float = 0.15
const COLOR := Color(0.4, 1.0, 0.55)
const LINK_COLOR := Color(0.5, 1.0, 0.9)
const HURT_COLOR := Color(1.0, 0.35, 0.3)

@export var max_health: int = 1200
@export var radius: float = 30.0
## The ship must stay this close to charge the link.
@export var link_radius: float = 230.0
## Seconds of link needed (the link slowly drains while the ship is away).
@export var rescue_time: float = 12.0
@export var drain_rate: float = 0.25

var health: int = 0
## Fraction of decimal damage not removed yet (see _whole_damage).
var _damage_carry: float = 0.0
var progress: float = 0.0
var is_finished: bool = false
var is_linked: bool = false

var _rescuer: Node2D
var _time: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_layer = PLAYER_LAYER
	collision_mask = 0
	var shape := CircleShape2D.new()
	shape.radius = radius
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	health = max_health


## `rescuer` is the player ship.
func start(rescuer: Node2D) -> void:
	_rescuer = rescuer
	health = max_health
	progress = 0.0
	is_finished = false


func take_damage(raw_amount: float) -> void:
	if is_finished or raw_amount <= 0.0:
		return
	health = maxi(0, health - _whole_damage(raw_amount))
	_flash = FLASH_TIME
	health_changed.emit(health, max_health)
	if health <= 0:
		is_finished = true
		set_deferred(&"collision_layer", 0)
		destroyed.emit()


func _physics_process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta)
	if not is_finished:
		is_linked = is_instance_valid(_rescuer) and _rescuer.is_visible_in_tree() \
				and global_position.distance_squared_to(_rescuer.global_position) <= link_radius * link_radius
		var before: float = progress
		if is_linked:
			progress = minf(1.0, progress + delta / rescue_time)
		else:
			progress = maxf(0.0, progress - drain_rate * delta / rescue_time)
		if progress != before:
			rescue_progress_changed.emit(progress)
		if progress >= 1.0:
			is_finished = true
			is_linked = false
			set_deferred(&"collision_layer", 0)
			rescued.emit()
	queue_redraw()


func _draw() -> void:
	var r: float = radius
	# Link zone: a dashed ring that fills as the rescue charges.
	if not is_finished:
		var zone: Color = LINK_COLOR
		zone.a = 0.35 if is_linked else 0.18
		var dashes: int = 32
		for i: int in dashes:
			if i % 2 == 0:
				var a: float = TAU * float(i) / float(dashes) + _time * 0.3
				draw_arc(Vector2.ZERO, link_radius, a, a + TAU / float(dashes), 4, zone, 2.0)
		draw_arc(Vector2.ZERO, r + 16.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 48, LINK_COLOR, 6.0, true)
		if is_linked and is_instance_valid(_rescuer):
			var to_rescuer: Vector2 = to_local(_rescuer.global_position)
			var beam: Color = LINK_COLOR
			beam.a = 0.4 + 0.3 * sin(_time * 18.0)
			draw_line(Vector2.ZERO, to_rescuer, beam, 2.0)
	# Damaged hull: a tilted ship with a blinking distress light.
	var ship: Dictionary = PixelDesigns.simple_ship(PackedVector2Array([Vector2(1.0, 0.0), Vector2(-0.7, 0.6),
			Vector2(-0.4, 0.0), Vector2(-0.7, -0.6)]), COLOR, [[Vector2(0.3, 0.0), 0.16]])
	var tint: Color = Color.WHITE
	if is_finished and health <= 0:
		tint = Color(0.45, 0.45, 0.5, 0.6)  # wreck
	elif _flash > 0.0:
		tint = Color(2.2, 1.0, 0.9)
	PixelShipArt.get_custom("distressed_ship", ship, r * float(ship.span), PixelArt.NEUTRAL_EDGE).draw_at(self, Vector2.ZERO, 0.0, tint)
	if not is_finished and fmod(_time, 0.8) < 0.4:
		draw_circle(Vector2(-r * 0.1, 0), 6.0, HURT_COLOR)
	# Health bar.
	var width: float = 56.0
	var ratio: float = float(health) / float(maxi(1, max_health))
	draw_rect(Rect2(-width * 0.5, -r - 30.0, width, 5.0), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-width * 0.5, -r - 30.0, width * ratio, 5.0), COLOR)


## Player damage can be decimal (1.25): health stays whole and the fraction
## carries over to the next hit, so 4 hits of 1.25 remove exactly 5.
func _whole_damage(raw_amount: float) -> int:
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	return whole
