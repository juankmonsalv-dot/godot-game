class_name EnemyTheme
extends Resource
## An enemy theme (creatures, pirates, nebula...). Each floor rolls one theme
## of its stage and brings some of its squads on top of the floor's own.
## Catalog lives in game/data/themes/.

@export var id: StringName = &""
@export var display_name: String = ""
## Stage (1-3) the theme belongs to.
@export_range(1, 9) var stage: int = 1
@export var squads: Array[SquadData] = []
## Color of the floor banner line that names the theme.
@export var color: Color = Color.WHITE


## Threat of a squad: sum of EnemyData.threat of its members.
static func squad_threat(squad: SquadData) -> int:
	var total: int = 0
	for member: SquadMember in squad.members:
		if member.enemy != null:
			total += member.count * member.enemy.threat
	return total
