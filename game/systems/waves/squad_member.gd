class_name SquadMember
extends Resource
## One line of a squad: which enemy and how many of it.

@export var enemy: EnemyData
@export_range(1, 100) var count: int = 1
