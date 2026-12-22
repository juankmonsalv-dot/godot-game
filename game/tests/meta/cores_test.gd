extends SceneTree
## Núcleos economy, build/mastery challenges, daily missions and the debug
## buttons: CoreRewards, RunTracker paying cores (floor, boss, win, flawless),
## BuildCondition read from the run snapshot, MissionBoard by day, MissionPanel.
## Run: godot --headless --path game -s res://tests/meta/cores_test.gd

const PROFILE_SCRIPT: String = "res://autoload/profile.gd"
const TEST_PATH: String = "user://cores_test.json"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean()
	_test_rewards()
	_test_build_condition()
	_test_missions()
	_test_real_catalogs()
	await _test_tracker()
	await _test_panel_and_debug()
	_clean()
	if _failures == 0:
		print("cores_test: OK")
	quit(1 if _failures > 0 else 0)


func _test_rewards() -> void:
	var rewards := CoreRewards.new()
	_check(rewards.for_boss(1) == 3 and rewards.for_boss(2) == 5 and rewards.for_boss(3) == 8, "boss cores by stage")
	_check(rewards.for_boss(9) == 8, "later stages use the last value")


func _test_build_condition() -> void:
	var condition := BuildCondition.new()
	condition.items = PackedStringArray(["a", "b", "c", "d"])
	condition.min_items = 3
	_check(not condition.is_met({}), "no run snapshot: not met")
	_check(not condition.is_met({"_run": {"items": ["a", "b", "x"]}}), "2 of the list is not enough")
	_check(condition.is_met({"_run": {"items": ["a", "b", "d"]}}), "3 of the list meets it")
	condition.ship = &"tank"
	_check(not condition.is_met({"_run": {"items": ["a", "b", "d"], "ship": "laser"}}), "other ship fails")
	condition.require_win = true
	_check(not condition.is_met({"_run": {"items": ["a", "b", "d"], "ship": "tank", "won": false}}), "needs a win")
	_check(condition.is_met({"_run": {"items": ["a", "b", "d"], "ship": "tank", "won": true}}), "ship + win")
	# Through the profile: only check_milestones(run) can grant it.
	var milestone := MilestoneData.new()
	milestone.id = &"build_test"
	milestone.cores = 7
	var plain := BuildCondition.new()
	plain.items = PackedStringArray(["a", "b", "c"])
	milestone.condition = plain
	var catalog := MilestoneCatalog.new()
	catalog.milestones.append(milestone)
	var profile: Node = _new_profile(catalog)
	profile.add_stat(&"enemies_killed")
	_check(not profile.has_milestone(&"build_test"), "stat changes do not grant build challenges")
	profile.check_milestones({"items": ["a", "b", "c"]})
	_check(profile.has_milestone(&"build_test") and profile.get_cores() == 7, "run snapshot grants it with cores")
	_check(not profile.get_stats().has("_run"), "the snapshot is not saved as a stat")
	profile.free()
	_clean()


func _test_missions() -> void:
	var catalog := MissionCatalog.new()
	for i: int in 5:
		var mission := MissionData.new()
		mission.id = StringName("m%d" % i)
		mission.title = "Destruye %d enemigos"
		mission.stat = &"enemies_killed"
		mission.amount = 2
		mission.cores = 4
		catalog.missions.append(mission)
	var profile: Node = _new_profile(null)
	profile.add_stat(&"enemies_killed", 10)
	var day_one: Array = MissionBoard.refresh(profile, catalog, "2026-12-18")
	_check(day_one.size() == 3, "3 missions a day")
	_check(int(day_one[0]["base"]) == 10, "progress starts from today's stat")
	var again: Array = MissionBoard.refresh(profile, catalog, "2026-12-18")
	_check(str(again) == str(day_one), "same missions all day")
	_check(MissionBoard.check(profile, catalog).is_empty() or MissionBoard.today() != "2026-12-18",
			"nothing paid without progress")
	# Today's real date for check(): reset to today first.
	MissionBoard.refresh(profile, catalog, MissionBoard.today())
	profile.add_stat(&"enemies_killed", 2)
	var paid: Array[MissionData] = MissionBoard.check(profile, catalog)
	_check(paid.size() == 3 and profile.get_cores() == 12, "finished missions pay their cores")
	_check(MissionBoard.check(profile, catalog).is_empty() and profile.get_cores() == 12, "paid once")
	var next_day: Array = MissionBoard.refresh(profile, catalog, "2099-01-01")
	_check(next_day.size() == 3 and not bool(next_day[0]["done"]), "a new day brings fresh missions")
	profile.save_profile()
	profile.load_profile()
	_check(str(profile.get_missions().get("day", "")) == "2099-01-01", "missions are saved")
	profile.free()
	_clean()


func _test_real_catalogs() -> void:
	var missions: MissionCatalog = load(MissionBoard.CATALOG_PATH) as MissionCatalog
	_check(missions != null and missions.missions.size() >= 10 and missions.active_count == 3, "mission catalog loads")
	for mission: MissionData in missions.missions:
		_check(mission.cores > 0 and mission.stat != &"", "mission %s pays and has a stat" % mission.id)
	var milestones: MilestoneCatalog = load("res://data/meta/milestone_catalog.tres") as MilestoneCatalog
	var builds: int = 0
	for milestone: MilestoneData in milestones.milestones:
		if milestone.condition is BuildCondition:
			builds += 1
			for id: String in (milestone.condition as BuildCondition).items:
				_check(ResourceLoader.exists("res://data/items/%s.tres" % id), "build item %s exists" % id)
	_check(builds == 5, "5 build challenges")
	for ship: String in ["fighter", "tank", "laser", "crystal", "swarm", "drill", "ghost",
			"reactor", "cultist"]:
		_check(milestones.get_milestone(StringName("flawless_" + ship)) != null, "flawless %s" % ship)
		_check(milestones.get_milestone(StringName("master_" + ship)) != null, "mastery %s" % ship)
	var rewards: CoreRewards = load("res://data/meta/core_rewards.tres") as CoreRewards
	_check(rewards != null and rewards.per_floor == 1 and rewards.per_win == 10, "core rewards load")


func _test_tracker() -> void:
	var profile: Node = root.get_node_or_null(^"Profile")
	_check(profile != null, "Profile autoload is registered")
	if profile == null:
		return
	profile.file_path = TEST_PATH
	profile.show_notices = false
	profile.load_profile()
	var game: Node = root.get_node(^"Game")
	var ship: ShipData = load("res://data/ships/tank.tres") as ShipData
	game.set(&"selected_ship", ship)
	var spawner := WaveSpawner.new()
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate()
	var world := Node2D.new()
	root.add_child(world)
	world.add_child(spawner)
	world.add_child(player)
	var tracker := RunTracker.new()
	tracker.spawner = spawner
	tracker.player = player
	world.add_child(tracker)
	await process_frame
	spawner.wave_cleared.emit(null)
	_check(tracker.cores_earned == 1 and profile.get_cores() == 1, "1 core per floor")
	tracker._on_boss_fight_started(null)
	spawner.boss_defeated.emit(null, Vector2.ZERO)
	_check(tracker.cores_earned == 4, "first boss gives 3")
	_check(profile.get_stat(ProfileStats.flawless_boss(&"tank")) == 1, "boss without damage counts as flawless")
	_check(profile.has_milestone(&"flawless_tank"), "Intocable: Tanque reached")
	var cores_before: int = profile.get_cores()
	tracker._on_boss_fight_started(null)
	player.take_damage(1)
	spawner.boss_defeated.emit(null, Vector2.ZERO)
	_check(profile.get_cores() - cores_before == 5, "second boss gives 5")
	_check(tracker.flawless_bosses == 1, "a hit during the fight is not flawless")
	tracker.win_run()
	_check(tracker.won and profile.get_stat(ProfileStats.RUNS_WON) == 1, "win counted")
	_check(profile.get_stat(ProfileStats.ship_wins(&"tank")) == 1 and profile.has_milestone(&"master_tank"),
			"mastery for the ship")
	_check(profile.get_stat(ProfileStats.CORES_EARNED) == 19, "cores earned in runs: 1+3+5+10")
	_check(tracker.summary.cores == 19 and tracker.summary.reason == RunSummary.Reason.VICTORY, "summary: cores and victory")
	world.free()
	game.set(&"selected_ship", null)
	profile.reset()
	_clean()


func _test_panel_and_debug() -> void:
	var profile: Node = root.get_node(^"Profile")
	profile.file_path = TEST_PATH
	profile.load_profile()
	var tools := DebugRunTools.new(self)
	tools.add_cores(100)
	_check(profile.get_cores() == 100, "+100 Núcleos button")
	tools.unlock_all()
	_check(profile.get_locked("item:").is_empty(), "unlock all opens every item")
	_check(profile.is_unlocked("stage:3") and profile.is_unlocked("key:stage_2"), "unlock all opens keys and stages")
	var panel := MissionPanel.new()
	root.add_child(panel)
	await process_frame
	_check(panel.get_row_texts().size() == 3, "menu shows 3 missions")
	panel.free()
	profile.reset()
	_clean()


func _new_profile(catalog: MilestoneCatalog) -> Node:
	var profile: Node = (load(PROFILE_SCRIPT) as GDScript).new()
	profile.file_path = TEST_PATH
	profile.catalog = catalog if catalog != null else MilestoneCatalog.new()
	profile.show_notices = false
	root.add_child(profile)
	return profile


func _clean() -> void:
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
