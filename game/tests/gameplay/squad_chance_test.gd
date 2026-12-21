extends SceneTree
## Squad chance per floor: rises with the floor, floors 1-2 bring few loose ships
## of mixed types, and extra_squad_chance (items, events) makes squads likelier.
## Run: godot --headless --path game -s res://tests/gameplay/squad_chance_test.gd

const ROLLS: int = 300

var _failed: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 0
	spawner.themes_enabled = true
	root.add_child(spawner)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var rolls := WaveRolls.new(spawner, rng)

	var previous: float = 0.0
	var averages: Array[float] = []
	for n: int in range(1, 21):
		var wave: WaveData = load("res://data/waves/floor_%02d.tres" % n)
		_check(wave.squad_chance >= previous, "floor %d: squad chance never drops" % n)
		previous = wave.squad_chance
		if not wave.has_boss():
			var stats: Dictionary = _play(rolls, wave, 0.0)
			averages.append(stats.threat)
			print("floor %d: %.0f %% squads, %.1f enemies, %.1f types, %.1f per squad, threat %.1f" % [n, stats.squads * 100.0, stats.enemies, stats.types, stats.squad_size, stats.threat])
	_check(is_equal_approx(previous, 1.0), "late floors always bring squads")
	for i: int in range(1, 6):
		_check(averages[i] > averages[i - 1], "floor %d is more dangerous than floor %d" % [i + 1, i])

	var first: WaveData = load("res://data/waves/floor_01.tres")
	var calm: Dictionary = _play(rolls, first, 0.0)
	var worse: Dictionary = _play(rolls, first, 0.5)
	print("floor 1 + Apuesta: %.0f %% squads, %.1f enemies" % [worse.squads * 100.0, worse.enemies])
	_check(calm.enemies <= 8.0, "floor 1 is calm")
	_check(calm.types >= 2.5, "floor 1 mixes enemy types")
	_check(calm.repeats == 0, "a loose group never repeats the previous type")
	_check(calm.top_threat <= 2, "floor 1 brings no dangerous enemies")
	_check(absf(worse.squads - 0.5) < 0.06, "extra squad chance adds to the floor's")
	_check(is_zero_approx(WaveRolls.second_squad_chance(first, 0.5)), "no second squads while there is room")

	var late: WaveData = load("res://data/waves/floor_10.tres")
	_check(is_equal_approx(WaveRolls.second_squad_chance(late, 0.5), 0.5), "late floors: the extra chance is a second squad")
	_check(is_zero_approx(WaveRolls.second_squad_chance(late, 0.0)), "no extra chance, no second squad")

	_check(is_zero_approx(calm.squads), "floor 1 has no squads")
	var floor_10: WaveData = load("res://data/waves/floor_10.tres")
	var floor_15: WaveData = load("res://data/waves/floor_15.tres")
	var trio: SquadData = load("res://data/squads/chaser_trio.tres")
	var most: int = trio.members[0].enemy.max_squad_size
	_check(floor_10.get_squad_size(trio) == roundi(most * 0.5), "floor 10: squads at 50 % of the enemy's maximum")
	_check(floor_15.get_squad_size(trio) == roundi(most * 1.25), "floor 15: squads at 125 %")
	_check(WaveRolls.size_squad(trio, floor_15).get_size() == floor_15.get_squad_size(trio), "the squad arrives with that size")
	for n: int in range(16, 20):
		var harder: WaveData = load("res://data/waves/floor_%02d.tres" % n)
		var easier: WaveData = load("res://data/waves/floor_%02d.tres" % (n - 1))
		_check(harder.squad_size > easier.squad_size, "floor %d: bigger squads than floor %d" % [n, n - 1])
	var escort: SquadData = load("res://data/squads/escort.tres")
	_check(WaveRolls.size_squad(escort, first).members.size() == 2, "small squads keep their types")
	var carrier: SquadData = load("res://data/squads/carrier_solo.tres")
	_check(floor_15.get_squad_size(carrier) == 1, "carriers always come alone")

	var ambush: WaveSpawn = first.spawns[0].duplicate()
	ambush.always_squad = true
	for i: int in 50:
		_check(rolls.roll_drop(ambush, first, 0.0).id != &"loose_group", "ambush lines are always squads")
	print("squad_chance_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


## Averages of ROLLS plays of the floor's timeline.
func _play(rolls: WaveRolls, wave: WaveData, extra_chance: float) -> Dictionary:
	var drops: int = 0
	var squads: int = 0
	var squad_ships: int = 0
	var enemies: int = 0
	var threat: int = 0
	var types: int = 0
	var repeats: int = 0
	var top_threat: int = 0
	for i: int in ROLLS:
		rolls.roll_theme(wave, WaveSpawner.TimelineMode.ONCE)
		var seen: Dictionary = {}
		var last_loose: EnemyData = null
		for spawn: WaveSpawn in wave.spawns:
			for n: int in spawn.times:
				var squad: SquadData = rolls.roll_drop(spawn, wave, extra_chance)
				drops += 1
				enemies += squad.get_size()
				threat += EnemyTheme.squad_threat(squad)
				top_threat = maxi(top_threat, EnemyTheme.top_threat(squad))
				for member: SquadMember in squad.members:
					seen[member.enemy] = true
				if squad.id != &"loose_group":
					squads += 1
					squad_ships += squad.get_size()
					continue
				if squad.members[0].enemy == last_loose:
					repeats += 1
				last_loose = squad.members[0].enemy
		types += seen.size()
	return {"squads": float(squads) / float(drops), "enemies": float(enemies) / float(ROLLS),
			"types": float(types) / float(ROLLS), "repeats": repeats, "threat": float(threat) / float(ROLLS), "squad_size": float(squad_ships) / maxf(1.0, float(squads)), "top_threat": top_threat}


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		printerr("FAIL: ", message)
