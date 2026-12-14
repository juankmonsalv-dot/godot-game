class_name SquadMember
extends Resource
## One line of a squad: which enemy and how many of it, optionally as a
## variant (Overcharged, Kamikaze, Titan...).

@export var enemy: EnemyData
@export_range(1, 100) var count: int = 1
## Every enemy of this line comes as this variant. Empty = plain, unless
## the floor rolls one (WaveData.affix_chance).
@export var affix: EnemyAffix
