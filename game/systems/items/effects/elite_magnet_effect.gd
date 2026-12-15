class_name EliteMagnetEffect
extends ItemEffect
## Imán de élites: more enemies come as variants (Overcharged, Titan,
## Kamikaze) and every variant killed drops a pile of scrap.

## Added to each floor's variant chance (0.15 = +15 %).
@export_range(0.0, 1.0) var extra_chance: float = 0.15
## Variants used on floors that have none of their own (the first floors).
@export var affixes: Array[EnemyAffix] = []
## Scrap pieces each variant drops when killed.
@export_range(1, 20) var scrap_pieces: int = 3


func create_node() -> ItemEffectNode:
	return EliteMagnetNode.new()
