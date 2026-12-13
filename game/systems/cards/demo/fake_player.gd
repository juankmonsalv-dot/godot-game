extends Node2D
## Stand-in for the real ship (issue #1) with the same stat names,
## so the cards can be tested before the ship exists.

signal hp_changed(hp: int, max_hp: int)

@export var max_hp: int = 3
@export var hp: int = 2
@export var move_speed: float = 300.0
@export var damage: int = 1
@export var attack_speed: float = 4.0
@export var projectile_speed: float = 800.0


func _ready() -> void:
	add_to_group(&"player")


func heal(amount: int) -> void:
	hp = mini(hp + amount, max_hp)
	hp_changed.emit(hp, max_hp)


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(24, 0), Vector2(-16, -16), Vector2(-8, 0), Vector2(-16, 16)]), Color(0.6, 0.9, 1.0))
