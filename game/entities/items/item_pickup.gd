class_name ItemPickup
extends Area2D
## An item lying in the arena. The ship takes it by flying into it.
## Collision: no layer, mask 1 (only notices the player). Bullets ignore it.
## Placeholder art: a glowing hexagon in the item's color inside a ring in the
## rarity's neon color, with one pip per rarity tier (1-4) above it. The name
## is written in the rarity color, with the rarity and effect below it.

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
	_name_label.modulate = item.get_rarity_color()
	_description_label.text = "%s · %s" % [item.get_rarity_label(), item.description]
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
	var rarity_color: Color = item.get_rarity_color()
	var glow: Color = rarity_color
	glow.a = 0.18
	if item.rarity == ItemData.Rarity.LEGENDARY:
		glow.a = 0.22 + 0.12 * sin(_time * 4.0)
	draw_circle(center, RADIUS * 1.5, glow)
	draw_arc(center, RADIUS * 1.25, 0.0, TAU, 32, rarity_color, 2.0, true)
	draw_polyline(points, item.color, 3.0, true)
	draw_circle(center, RADIUS * 0.35, item.color)
	# One pip per tier: 1 common ... 4 legendary.
	var pips: int = item.rarity + 1
	var pip_y: float = center.y - RADIUS * 1.25 - 9.0
	for i: int in pips:
		var pip := Vector2((i - (pips - 1) * 0.5) * 11.0, pip_y)
		draw_colored_polygon(PackedVector2Array([pip + Vector2(0, -4), pip + Vector2(4, 0),
				pip + Vector2(0, 4), pip + Vector2(-4, 0)]), rarity_color)


func _on_body_entered(body: Node2D) -> void:
	if _time >= ARM_DELAY and body is Player:
		collect()
