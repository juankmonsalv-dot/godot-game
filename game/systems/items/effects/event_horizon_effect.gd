class_name EventHorizonEffect
extends ItemEffect
## Horizonte de sucesos (prize of the secret stage): when enough enemy bullets
## come close, the ship swallows them and gives them back as a shockwave,
## stronger with each bullet. Then it recharges.

@export var cooldown: float = 10.0
## Reach of the pull that swallows bullets.
@export var absorb_radius: float = 230.0
## Bullets inside the reach needed to go off: it is not wasted on a single one.
@export_range(1, 50) var min_bullets: int = 3
@export var blast_radius: float = 320.0
@export var base_damage: int = 100
@export var damage_per_bullet: int = 30
## Bullets counted for the damage at most.
@export var max_bullets: int = 25
@export var color: Color = Color(0.72, 0.42, 1.0)


func create_node() -> ItemEffectNode:
	return EventHorizonNode.new()
