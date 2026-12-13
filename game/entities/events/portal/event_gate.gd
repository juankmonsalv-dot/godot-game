class_name EventGate
extends Area2D
## A ring in the arena that the ship flies into: the unstable portal, or the
## merchant's "keep going" gate. It can close by itself after `lifetime`
## seconds (0 = never). Collision: no layer, mask 1 (only notices the ship).

signal entered()
signal closed()

enum Style { PORTAL, EXIT }

const ARM_DELAY: float = 0.6
const PORTAL_COLOR := Color(0.85, 0.3, 1.0)
const EXIT_COLOR := Color(0.4, 0.9, 1.0)

@export var style: Style = Style.PORTAL
@export var radius: float = 56.0
## Seconds before it closes on its own. 0 = stays open.
@export var lifetime: float = 0.0
@export var caption: String = ""

var time_left: float = 0.0
var is_open: bool = false

var _time: float = 0.0
var _label: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var shape := CircleShape2D.new()
	shape.radius = radius * 0.7
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.size = Vector2(320.0, 28.0)
	_label.position = Vector2(-160.0, radius + 14.0)
	add_child(_label)
	body_entered.connect(_on_body_entered)


func open(at: Vector2) -> void:
	global_position = at
	time_left = lifetime
	is_open = true
	_time = 0.0
	show()


func close() -> void:
	if not is_open:
		return
	is_open = false
	hide()
	closed.emit()


func _process(delta: float) -> void:
	if not is_open:
		return
	var was_armed: bool = _time >= ARM_DELAY
	_time += delta
	if not was_armed and _time >= ARM_DELAY:
		for body: Node2D in get_overlapping_bodies():
			_on_body_entered(body)
		if not is_open:
			return
	if lifetime > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			close()
			return
	_label.text = caption if lifetime <= 0.0 else "%s (%d)" % [caption, ceili(time_left)]
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if is_open and _time >= ARM_DELAY and body is Player:
		is_open = false
		hide()
		entered.emit()


func _draw() -> void:
	var color: Color = PORTAL_COLOR if style == Style.PORTAL else EXIT_COLOR
	if lifetime > 0.0 and time_left < 3.0 and fmod(time_left, 0.4) < 0.15:
		color.a = 0.4  # About to collapse.
	var glow: Color = color
	glow.a *= 0.18
	draw_circle(Vector2.ZERO, radius * 1.5, glow)
	if style == Style.PORTAL:
		# Unstable swirl: arcs at different speeds and a wobbling rim.
		for i: int in 4:
			var r: float = radius * (0.3 + 0.18 * float(i))
			var start: float = _time * (2.0 + float(i)) * (1.0 if i % 2 == 0 else -1.0)
			draw_arc(Vector2.ZERO, r, start, start + PI * 1.2, 20, color, 3.0, true)
		draw_arc(Vector2.ZERO, radius * (1.0 + 0.05 * sin(_time * 9.0)), 0.0, TAU, 40, color, 4.0, true)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, color, 4.0, true)
		var chevron: float = fmod(_time * 30.0, 20.0)
		for i: int in 3:
			var x: float = -18.0 + float(i) * 14.0 + chevron * 0.3
			draw_polyline(PackedVector2Array([Vector2(x, -12), Vector2(x + 10, 0), Vector2(x, 12)]), color, 3.0)
