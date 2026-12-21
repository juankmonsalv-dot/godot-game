class_name QuestStep
extends Resource
## One step of a quest chain: the QuestDirector marks a portal of the next
## floor with it (quest_tag + map_text) and, when the player flies there,
## changes that floor's wave. Clearing the floor completes the step.

## Short name of the step (banners, tests). Spanish.
@export var title: String = ""
## Shown on the marked portal of the map. Spanish.
@export var map_text: String = ""
## Banner when the step points to its portal ("las instrucciones marcan...").
@export_multiline var start_text: String = ""
## The marked node becomes this type (never the boss: a step that can only
## point at the boss keeps it as it is).
@export var node_type: MapNode.Type = MapNode.Type.COMBAT

@export_group("Wave of the marked node")
## Squads appear this close around the ship (0 = the floor's own distances).
## Small numbers + opening_squads = "surrounded".
@export_range(0.0, 1000.0) var spawn_radius_min: float = 0.0
@export_range(0.0, 1000.0) var spawn_radius_max: float = 0.0
## Extra squads of the floor that all appear at once when the wave starts.
@export_range(0, 10) var opening_squads: int = 0
@export_range(0.1, 5.0) var enemy_health_multiplier: float = 1.0
@export_range(0.1, 5.0) var enemy_damage_multiplier: float = 1.0


func changes_wave() -> bool:
	return spawn_radius_max > 0.0 or opening_squads > 0 or enemy_health_multiplier != 1.0 \
			or enemy_damage_multiplier != 1.0


## A copy of `wave` with this step's changes (the .tres stays untouched).
## Returns `wave` itself when the step changes nothing.
func apply_to(wave: WaveData) -> WaveData:
	if wave == null or not changes_wave():
		return wave
	var copy: WaveData = wave.duplicate() as WaveData
	copy.spawns = wave.spawns.duplicate()
	if spawn_radius_max > 0.0:
		copy.spawn_radius_min = minf(spawn_radius_min, spawn_radius_max)
		copy.spawn_radius_max = spawn_radius_max
	copy.enemy_health_multiplier *= enemy_health_multiplier
	copy.enemy_damage_multiplier *= enemy_damage_multiplier
	if opening_squads > 0:
		var options: Array[SquadData] = []
		for spawn: WaveSpawn in wave.spawns:
			for squad: SquadData in spawn.get_choices():
				if not options.has(squad):
					options.append(squad)
		if not options.is_empty():
			var ambush := WaveSpawn.new()
			ambush.squad_options = options
			ambush.always_squad = true
			ambush.start_time = 0.0
			ambush.times = opening_squads
			ambush.interval = 0.0
			copy.spawns.append(ambush)
	return copy
