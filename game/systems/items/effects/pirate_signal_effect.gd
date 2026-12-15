class_name PirateSignalEffect
extends ItemEffect
## Señal pirata: some floors bring one extra pirate. Kill it before it
## escapes and it drops a pile of scrap; if it gets away it steals money.

## Chance per floor (0.2 = one floor in five).
@export_range(0.0, 1.0) var chance: float = 0.2
## The pirate ship (a regular enemy: floor health and speed apply).
@export var enemy: EnemyData
## Seconds into the floor when it may show up (random between both).
@export var arrive_min: float = 3.0
@export var arrive_max: float = 8.0
## Seconds it stays before escaping.
@export_range(1.0, 60.0) var escape_time: float = 15.0
## Money stolen when it escapes: this share of what you hold, at least
## steal_min (never more than you have).
@export_range(0.0, 1.0) var steal_fraction: float = 0.15
@export var steal_min: int = 5
## Scrap pieces it drops when killed.
@export_range(0, 30) var scrap_pieces: int = 6
## Distance from the ship where it appears.
@export var spawn_distance: float = 520.0
@export var color: Color = Color(1.0, 0.3, 0.45, 1.0)


func create_node() -> ItemEffectNode:
	return PirateSignalNode.new()
