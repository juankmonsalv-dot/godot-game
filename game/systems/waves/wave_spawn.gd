class_name WaveSpawn
extends Resource
## One line of a floor's timeline: a squad from the catalog, when it first
## appears and how many times it repeats. With squad_options, every copy
## picks one of them at random, so the same floor plays out differently.

@export var squad: SquadData
## If not empty, each copy is one of these at random (squad is then ignored).
@export var squad_options: Array[SquadData] = []
## True = every copy is a whole squad, whatever WaveData.squad_chance says (ambushes).
@export var always_squad: bool = false
## Seconds after the wave starts.
@export_range(0.0, 300.0) var start_time: float = 0.0
## How many copies of the squad appear in total.
@export_range(1, 100) var times: int = 1
## Seconds between copies.
@export_range(0.0, 60.0) var interval: float = 2.0


## The squads this line can bring (empty ones left out).
func get_choices() -> Array[SquadData]:
	var choices: Array[SquadData] = []
	if squad_options.is_empty():
		if squad != null and squad.get_size() > 0:
			choices.append(squad)
		return choices
	for option: SquadData in squad_options:
		if option != null and option.get_size() > 0:
			choices.append(option)
	return choices


func has_squads() -> bool:
	return not get_choices().is_empty()


func pick_squad(rng: RandomNumberGenerator) -> SquadData:
	var choices: Array[SquadData] = get_choices()
	if choices.is_empty():
		return null
	return choices[rng.randi_range(0, choices.size() - 1)]


## Enemies this line brings (average when it picks between squad options).
func get_total_enemies() -> int:
	var choices: Array[SquadData] = get_choices()
	if choices.is_empty():
		return 0
	var size: int = 0
	for choice: SquadData in choices:
		size += choice.get_size()
	return roundi(float(times * size) / float(choices.size()))


## Seconds from the wave start until the last copy appears.
func get_last_spawn_time() -> float:
	return start_time + interval * float(times - 1)
