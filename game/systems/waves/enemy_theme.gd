class_name EnemyTheme
extends Resource
## An enemy theme (creatures, pirates, nebula...). Each floor rolls one theme
## of its stage and brings some of its squads on top of the floor's own.
## Catalog lives in game/data/themes/.

@export var id: StringName = &""
@export var display_name: String = ""
## Stage (1-3) the theme belongs to.
@export_range(1, 9) var stage: int = 1
## How often it is rolled against the other themes of its stage (1 = like any other).
@export_range(0.0, 5.0) var roll_weight: float = 1.0
@export var squads: Array[SquadData] = []
## Color of the floor banner line that names the theme.
@export var color: Color = Color.WHITE
## Ring around the sprites of its enemies (never cyan: that is the player's colour).
@export var edge_color: Color = Color("#ff5d4a")
## Colour of its enemies' shots (EnemyProjectile keeps it unless it is the player's cyan-blue).
@export var projectile_color: Color = Color(1.0, 0.55, 0.2)


## Threat of a squad: sum of EnemyData.threat of its members.
static func squad_threat(squad: SquadData) -> int:
	var total: int = 0
	for member: SquadMember in squad.members:
		if member.enemy != null:
			total += member.count * member.enemy.threat
	return total


## Threat of the most dangerous enemy of a squad.
static func top_threat(squad: SquadData) -> int:
	var top: int = 0
	for member: SquadMember in squad.members:
		if member.enemy != null:
			top = maxi(top, member.enemy.threat)
	return top
