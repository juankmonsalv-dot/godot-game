class_name ItemPickup
extends Area2D
## An item lying in the arena. The ship takes it by flying into it.
## Collision: no layer, mask 1 (only notices the player). Bullets ignore it.
## Placeholder art: a glowing hexagon in the item's color, with its name and
## effect written below so the player can choose.

signal collected(pickup: ItemPickup)

const RADIUS: float = 26.0
const BOB_HEIGHT: float = 6.0
const BOB_SPEED: float = 3.0
## Seconds before it can be taken, so it is never grabbed by accident on spawn.
const ARM_DELAY: float = 0.4

@export var item: ItemData

var _time: float = 0.0
var _taken: bool = false

@onready var _name_label: Label = $NameLabel
@onready var _description_label: Label = $DescriptionLabel


func _ready() -> void:
	if item == null:
		push_error("ItemPickup: no item assigned")
		return
	_name_label.text = item.display_name
	_name_label.modulate = item.color
	_description_label.text = item.description
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	var was_armed: bool = _time >= ARM_DELAY
	_time += delta
	if not was_armed and _time >= ARM_DELAY:
		# The ship may already be on top of it: entering again is not needed.
		for body: Node2D in get_overlapping_bodies():
			_on_body_entered(body)
	queue_redraw()


## Takes the item (also used by tests). Emits collected only once.
func collect() -> void:
	if _taken:
		return
	_taken = true
	collected.emit(self)


func _draw() -> void:
	if item == null:
		return
	var center := Vector2(0.0, sin(_time * BOB_SPEED) * BOB_HEIGHT)
	var points := PackedVector2Array()
	for i: int in 7:
		points.append(center + Vector2.from_angle(TAU * i / 6.0 + _time * 0.8) * RADIUS)
	var glow: Color = item.color
	glow.a = 0.18
	draw_circle(center, RADIUS * 1.4, glow)
	draw_polyline(points, item.color, 3.0, true)
	draw_circle(center, RADIUS * 0.35, item.color)


func _on_body_entered(body: Node2D) -> void:
	if _time >= ARM_DELAY and body is Player:
		collect()
