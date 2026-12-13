class_name BountyEffect
extends ItemEffect
## Each floor one random enemy is marked; killing it drops a pile of scrap.

## Scrap pieces dropped by the marked enemy.
@export var scrap_pieces: int = 10
## The mark goes on one of the first enemies of the floor, picked at random
## among this share of them, so it shows up early.
@export_range(0.05, 1.0) var pick_window: float = 0.5
@export var color: Color = Color(1.0, 0.85, 0.2, 1.0)


func create_node() -> ItemEffectNode:
	return BountyNode.new()
