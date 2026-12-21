class_name SquadData
extends Resource
## A named group of enemies that always appears together, e.g. "3 chasers"
## or "2 chasers + 1 orbiter". The catalog lives in game/data/squads/;
## floors (WaveData) only say which squads come and when.

@export var id: StringName = &""
@export var display_name: String = ""
@export var members: Array[SquadMember] = []
## Members appear packed inside a circle of this radius (pixels).
@export_range(0.0, 400.0) var spread: float = 48.0


func get_size() -> int:
	var total: int = 0
	for member: SquadMember in members:
		total += member.count
	return total


## The member with the least dangerous enemy (null if the squad is empty).
func get_lightest_member() -> SquadMember:
	var lightest: SquadMember = null
	for member: SquadMember in members:
		if member.enemy != null and member.count > 0 \
				and (lightest == null or member.enemy.threat < lightest.enemy.threat):
			lightest = member
	return lightest
