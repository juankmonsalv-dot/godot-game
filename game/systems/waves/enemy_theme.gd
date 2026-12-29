class_name EnemyTheme
extends Resource
## An enemy theme (creatures, pirates, nebula...). Each stage of a run rolls one
## of its themes and keeps it up to its boss: its squads take the place of every
## line of the floors that brings any other enemy (WaveRolls).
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


## True for its own enemies and the guests its squads bring (snipers fly as corsairs with
## the pirates, chasers with the creatures). Other neutral ships (no theme) are strangers.
func is_home(enemy: EnemyData) -> bool:
	if enemy == null or enemy.theme == id:
		return true
	for squad: SquadData in squads:
		for member: SquadMember in squad.members:
			if member.enemy == enemy:
				return true
	return false


## True if the squad brings an enemy from outside the theme.
func has_strangers(squad: SquadData) -> bool:
	for member: SquadMember in squad.members:
		if not is_home(member.enemy):
			return true
	return false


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
