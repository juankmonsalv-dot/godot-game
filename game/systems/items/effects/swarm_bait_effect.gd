class_name SwarmBaitEffect
extends ItemEffect
## Cebo de enjambre: every floor brings one more squad of weak enemies, and
## each of them always drops scrap when killed.

## Weak enemy that makes up the squad.
@export var enemy: EnemyData
@export_range(1, 20) var count: int = 5
## Seconds after the floor starts when the squad shows up.
@export_range(0.0, 30.0) var delay: float = 4.0
## Scrap pieces each one drops for sure (on top of the usual random drop).
@export_range(1, 10) var scrap_per_enemy: int = 1
@export var color: Color = Color(1.0, 0.75, 0.3, 1.0)


func create_node() -> ItemEffectNode:
	return SwarmBaitNode.new()


## The squad, built once from the numbers above (shared by every floor).
func build_squad() -> SquadData:
	var member := SquadMember.new()
	member.enemy = enemy
	member.count = count
	var squad := SquadData.new()
	squad.id = &"swarm_bait"
	squad.display_name = "Enjambre del cebo"
	squad.members = [member]
	squad.spread = 70.0 + 12.0 * float(count)
	return squad
