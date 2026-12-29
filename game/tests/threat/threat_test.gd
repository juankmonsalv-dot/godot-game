extends SceneTree
## Automatic checks for the threat levels (issue #247): each rule starts at its
## level and keeps the ones below, every ship climbs on its own, a win pays and
## opens the next level (not in test mode), the selection screen only lets open
## levels through, and every boss has its extra attack in the last phase.
## Run: godot --headless --path game -s res://tests/threat/threat_test.gd
## Exits with code 1 if any check fails.

const TEST_PATH: String = "user://threat_test.json"
const BOSSES: Array[StringName] = [&"mother_leech", &"corsair", &"fortress", &"oracle", &"mirror", &"forge", &"fortress_elite",
		&"dredger", &"borer", &"ringmaster", &"medusa", &"midnight", &"orbital", &"king", &"source"]
const ARENA_BOUNDS := Rect2(-1150.0, -1150.0, 2300.0, 2300.0)

## Stands in for the ship: takes hits without dying.
class Dummy:
	extends Node2D
	var damage_taken: int = 0

	func take_damage(amount: int) -> void:
		damage_taken += amount

var _failures: int = 0
var _profile: Node
var _game: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_profile = root.get_node(^"Profile")
	_game = root.get_node(^"Game")
	_profile.file_path = TEST_PATH
	_profile.show_notices = false
	_profile.reset()
	_test_rules()
	_test_progress()
	await _test_wins()
	await _test_selection()
	await _test_run_start()
	await _test_boss_attacks()
	_test_beam_width()
	DifficultyModifiers.reset()
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("Threat: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _ship(id: String) -> ShipData:
	return load("res://data/ships/%s.tres" % id) as ShipData


func _wave(number: int) -> WaveData:
	return load("res://data/waves/floor_%02d.tres" % number) as WaveData


func _test_rules() -> void:
	DifficultyModifiers.reset()
	var affixes: Array[EnemyAffix] = [load("res://data/enemies/affixes/titan.tres")]
	var late: WaveData = _wave(16)
	_check(DifficultyModifiers.get_fire_rate(late) == 1.0 and DifficultyModifiers.get_projectile_speed(late) == 1.0
			and DifficultyModifiers.get_predictive_chance(late) == 0.0, "level 0 plays as always")
	_check(ThreatLevels.apply_to_wave(late, 16, affixes) == late, "level 0 keeps the floor's wave")
	DifficultyModifiers.threat_level = 1
	_check(is_equal_approx(DifficultyModifiers.get_fire_rate(late), late.enemy_fire_rate_multiplier)
			and is_equal_approx(DifficultyModifiers.get_projectile_speed(late), late.enemy_projectile_speed_multiplier),
			"level 1: bullets and fire rate follow the floor")
	_check(DifficultyModifiers.get_projectile_speed(_wave(1)) == 1.0, "level 1 never slows bullets down on the first floors")
	_check(DifficultyModifiers.get_predictive_chance(late) == 0.0, "level 1 does not aim ahead yet")
	DifficultyModifiers.threat_level = 2
	var harder: WaveData = ThreatLevels.apply_to_wave(late, 16, affixes)
	_check(harder != late and harder.affix_chance > late.affix_chance, "level 2: more variants")
	_check(ThreatLevels.apply_to_wave(_wave(1), 1, affixes).affix_chance == 0.0, "level 2: none on floor 1")
	var second: WaveData = ThreatLevels.apply_to_wave(_wave(2), 2, affixes)
	_check(second.affix_chance > 0.0 and second.affixes == affixes, "level 2: variants from floor 2")
	_check(_wave(2).affix_chance == 0.0, "the shared floor data is not changed")
	_check(ThreatLevels.apply_to_wave(_wave(7), 7, affixes) == _wave(7), "level 2: boss floors stay the same")
	DifficultyModifiers.threat_level = 3
	_check(is_equal_approx(DifficultyModifiers.get_predictive_chance(late), late.enemy_predictive_chance), "level 3: shooters aim ahead")
	var shop := Shop.new()
	_check(is_equal_approx(shop.get_price_multiplier(), 1.0), "level 3: normal prices")
	DifficultyModifiers.threat_level = 4
	_check(is_equal_approx(shop.get_price_multiplier(), 1.25), "level 4: the shop costs 25 % more")
	_check(DifficultyModifiers.get_fire_rate(late) > 1.0, "level 4 keeps the rules below")
	shop.free()
	DifficultyModifiers.reset()
	_check(DifficultyModifiers.threat_level == 0, "reset() clears the level")


func _test_progress() -> void:
	var tank: ShipData = _ship("tank")
	_check(ThreatLevels.highest_open(_profile, tank) == 0, "nothing open before the first win")
	_profile.add_stat(ProfileStats.ship_wins(&"tank"))
	_check(ThreatLevels.highest_open(_profile, tank) == 1, "a win (even from before this update) opens level 1")
	_check(ThreatLevels.highest_open(_profile, _ship("fighter")) == 0, "each ship climbs on its own")
	_check(ThreatLevels.playable(_profile, tank, 4, 1) == 1, "a level that is not open goes down to the highest open")
	_check(ThreatLevels.playable(_profile, tank, 1, 2) == 0, "no threat when starting on a later stage")
	_profile.set_stat_max(ProfileStats.ship_threat(&"tank"), ThreatLevels.max_level())
	_check(ThreatLevels.highest_open(_profile, tank) == ThreatLevels.max_level(), "the last level opens nothing past it")
	_profile.reset()


## Wins a run of the tank on `level`; returns its tracker's summary.
func _win(level: int, test_mode: bool = false) -> RunSummary:
	_game.selected_ship = _ship("tank")
	_game.is_test_mode = test_mode
	DifficultyModifiers.threat_level = level
	var world := Node2D.new()
	root.add_child(world)
	var tracker := RunTracker.new()
	world.add_child(tracker)
	await process_frame
	tracker.win_run()
	var summary: RunSummary = tracker.summary
	world.free()
	_game.is_test_mode = false
	_game.selected_ship = null
	return summary


func _test_wins() -> void:
	var first: RunSummary = await _win(0)
	_check(first.cores == 10 and first.threat_opened == 1, "first win: usual Núcleos and level 1 opened")
	var repeat: RunSummary = await _win(0)
	_check(repeat.threat_opened == 0, "winning again on level 0 opens nothing")
	var climbed: RunSummary = await _win(1)
	_check(climbed.cores == 15 and climbed.threat_level == 1 and climbed.threat_opened == 2, "winning on level 1: +5 Núcleos, opens 2")
	_check(ThreatLevels.highest_won(_profile, _ship("tank")) == 1, "the emblem is the highest level won")
	await _win(2, true)
	_check(ThreatLevels.highest_won(_profile, _ship("tank")) == 1, "test mode does not count")
	var top: RunSummary = await _win(ThreatLevels.max_level())
	_check(top.cores == 10 + 5 * ThreatLevels.max_level(), "the last level pays the most")
	_profile.load_profile()
	_check(ThreatLevels.highest_won(_profile, _ship("tank")) == ThreatLevels.max_level(), "the level won is saved")
	_profile.reset()
	DifficultyModifiers.reset()


func _test_selection() -> void:
	_profile.unlock("ship:tank")
	_profile.unlock("stage:2")
	_profile.add_stat(ProfileStats.ship_wins(&"tank"))
	_profile.set_stat_max(ProfileStats.ship_threat(&"tank"), 2)
	_game.threat_level = 0
	_game.start_stage = 1
	var screen: Control = (load("res://ui/menus/ship_select/ship_select.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	var picker: ThreatPicker = screen.get_threat_picker()
	var ids: Array = screen.get_ship_buttons().map(func(button: Button) -> String: return button.name)
	screen._project(ids.find("tank"), false)
	picker.get_buttons()[3].pressed.emit()
	_check(_game.threat_level == 3, "picking an open level sets it")
	picker.get_buttons()[4].pressed.emit()
	_check(_game.threat_level == 3 and picker.describe(4).begins_with("Bloqueada"), "a locked level stays locked and says why")
	screen.pick_stage(2)
	_check(_game.start_stage == 2 and _game.threat_level == 0, "a later stage goes back to level 0")
	picker.get_buttons()[2].pressed.emit()
	_check(_game.start_stage == 1 and _game.threat_level == 2, "a threat level goes back to stage 1")
	screen._project(ids.find("fighter"), false)
	_check(_game.threat_level == 0, "a ship without wins plays level 0")
	screen._project(ids.find("tank"), false)
	_check(_game.threat_level == 2, "the level comes back with the ship that has it")
	_check(screen.get_ship_buttons()[ids.find("tank")].has_node(^"Emblem")
			and not screen.get_ship_buttons()[ids.find("fighter")].has_node(^"Emblem"), "the emblem is only on ships that won a level")
	screen.free()


func _test_run_start() -> void:
	_game.selected_ship = _ship("tank")
	_game.threat_level = 5
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	root.add_child(run)
	await process_frame
	_check(DifficultyModifiers.threat_level == 3, "the run plays the highest level open (3), not the 5 asked for")
	run.free()
	_check(DifficultyModifiers.threat_level == 0, "leaving the run clears the level")
	_game.selected_ship = null
	_game.threat_level = 0
	_profile.reset()


func _start_boss(id: StringName) -> Boss:
	for child: Node in root.get_children():
		if child is Node2D:
			child.free()
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var target := Dummy.new()
	world.add_child(target)
	var spawner := WaveSpawner.new()
	spawner.prewarm_count = 4
	spawner.spawn_bounds = ARENA_BOUNDS
	world.add_child(spawner)
	var wave := WaveData.new()
	wave.boss = (load("res://data/bosses/%s.tres" % id) as BossData).duplicate() as BossData
	wave.boss.intro_time = 0.05
	spawner.start_wave(wave, target)
	return spawner.current_boss


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


## Hazards an extra attack put on the field.
func _hazards(boss: Boss) -> int:
	return boss.get_hazards().get_blast_count() + boss.get_hazards().get_beam_count()


func _test_boss_attacks() -> void:
	for id: StringName in BOSSES:
		DifficultyModifiers.threat_level = 5
		var boss: Boss = _start_boss(id)
		await _frames(12)
		boss._threat_attack_left = 0.0
		await _frames(2)
		var early: bool = is_zero_approx(boss._threat_attack_left)
		boss.health = 1 + floori(float(boss.max_health) * 0.3)
		boss.phase = boss.data.get_phase_count() - 1
		var before: int = _hazards(boss)
		await _frames(2)
		_check(boss.is_fighting and early and _hazards(boss) > before, "%s: extra attack, only in the last phase" % id)
		var target: Dummy = boss.get_target() as Dummy
		await _frames(150)
		_check(id == &"corsair" or id == &"oracle" or target.damage_taken > 0, "%s: standing still under it hurts" % id)
		boss.apply_damage(100000)
		await _frames(2)
		_check(boss.is_defeated and _hazards(boss) == 0, "%s: falling clears the attack" % id)
	DifficultyModifiers.threat_level = 4
	var calm: Boss = _start_boss(&"forge")
	await _frames(12)
	calm.phase = calm.data.get_phase_count() - 1
	calm._threat_attack_left = 0.0
	await _frames(2)
	_check(is_zero_approx(calm._threat_attack_left), "level 4: bosses keep their usual attacks")


## A beam hurts inside its lane and nowhere else.
func _test_beam_width() -> void:
	var boss: Boss = _start_boss(&"forge")
	var target: Dummy = boss.get_target() as Dummy
	var beam: Dictionary = {from = Vector2(-300.0, 0.0), to = Vector2(300.0, 0.0), width = 60.0, damage = 1}
	target.global_position = Vector2(0.0, 40.0)
	boss.get_hazards()._hurt_on_beam(beam)
	_check(target.damage_taken == 0, "a beam misses who is outside its lane")
	target.global_position = Vector2(0.0, 20.0)
	boss.get_hazards()._hurt_on_beam(beam)
	_check(target.damage_taken == 1, "a beam hurts who is inside its lane")
