extends SceneTree
## Boss keys and stages: the catalog, awarding a key once, start floors, a run
## started on stage 2 (floor, start bonus) and a first boss kill that drops a
## key while the run goes on; the stage picker and the menu shelf.
## Run: godot --headless --path game -s res://tests/meta/stage_keys_test.gd

const TEST_PATH: String = "user://stage_keys_test.json"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var profile: Node = root.get_node_or_null(^"Profile")
	_check(profile != null, "Profile autoload is registered")
	if profile == null:
		return _finish()
	profile.file_path = TEST_PATH
	profile.show_notices = false
	profile.load_profile()
	profile.reset()
	_test_catalog(profile)
	await _test_ship_select(profile)
	await _test_run(profile)
	profile.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH + ".bak"))
	_finish()


func _finish() -> void:
	if _failures == 0:
		print("stage_keys_test: OK")
	quit(1 if _failures > 0 else 0)


func _test_catalog(profile: Node) -> void:
	var keys: StageKeyCatalog = StageKeyCatalog.load_default()
	_check(keys != null and keys.keys.size() == 2, "two boss keys")
	_check(keys.for_boss_stage(1).id == &"stage_2" and keys.for_boss_stage(2).id == &"stage_3", "boss 1 and 2 drop keys")
	_check(keys.for_boss_stage(3) == null, "the last boss drops no key")
	_check(keys.for_stage(3).boss_stage == 2, "stage 3 is opened by boss 2's key")
	_check(keys.is_stage_open(profile, 1) and not keys.is_stage_open(profile, 2), "only stage 1 open at first")
	var key: StageKeyData = keys.key_to_award(profile, 1)
	_check(key != null and key.display_name == "Baliza del cinturón", "first kill of boss 1 awards its key")
	keys.award(profile, key)
	_check(profile.is_unlocked("key:stage_2") and keys.is_stage_open(profile, 2), "the key opens stage 2")
	_check(keys.key_to_award(profile, 1) == null, "a key drops only once")
	_check(keys.highest_open_stage(profile) == 2, "highest open stage")
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	var floors: Array[WaveData] = run.get(&"floors")
	_check(StageKeyCatalog.first_floor_of_stage(floors, 2) == 8, "stage 2 starts on floor 8")
	_check(StageKeyCatalog.first_floor_of_stage(floors, 3) == 15, "stage 3 starts on floor 15")
	run.free()


func _test_ship_select(profile: Node) -> void:
	var game: Node = root.get_node(^"Game")
	game.set(&"start_stage", 3)  # locked: falls back to 1
	var screen: Control = (load("res://ui/menus/ship_select/ship_select.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	var buttons: Array[Button] = screen.call(&"get_stage_buttons")
	_check(buttons.size() == 3, "three stage buttons")
	_check(int(game.get(&"start_stage")) == 1 and buttons[0].button_pressed, "a locked stage is not kept")
	_check(not buttons[1].disabled and buttons[2].disabled, "stage 2 open, stage 3 locked")
	screen.call(&"pick_stage", 3)
	_check(int(game.get(&"start_stage")) == 1, "a locked stage can't be picked")
	screen.call(&"pick_stage", 2)
	_check(int(game.get(&"start_stage")) == 2 and buttons[1].button_pressed, "picking stage 2")
	screen.free()
	var menu: Control = (load("res://ui/menus/main_menu/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	var shelf: Node = menu.get_node_or_null(^"KeyShelf")
	_check(shelf != null and shelf.get_child_count() == 3, "menu shows the key shelf")
	menu.free()


func _test_run(profile: Node) -> void:
	RunMap.auto_pick = true
	var game: Node = root.get_node(^"Game")
	game.set(&"start_stage", 2)
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	run.get_node(^"EventDirector").set(&"event_chance", 0.0)
	run.get_node(^"DecisionDirector").set(&"chance", 0.0)
	root.add_child(run)
	await process_frame
	var state: Node = root.get_node(^"GameState")
	_check(int(state.get(&"floor_number")) == 8, "a stage 2 run starts on floor 8")
	_check(int(state.get(&"money")) >= 120, "start bonus money")
	var inventory: ItemInventory = run.get_node(^"ItemInventory")
	_check(inventory.get_owned_ids().size() >= 3, "start bonus items")
	_check(run.call(&"_try_award_key", 2) == true, "first kill of boss 2 drops its key")
	_check(profile.is_unlocked("key:stage_3") and profile.is_unlocked("stage:3"), "boss 2's key opens stage 3")
	_check(_has_key_screen(run) and paused, "key screen shown over the paused arena")
	_check(run.get(&"_is_game_over") == false, "the key does not end the run")
	var screen: KeyFoundScreen = run.get(&"_key_screen")
	var button: Button = screen.find_child("ContinueButton", true, false) as Button
	button.pressed.emit()
	_check(screen.is_open(), "a tap from the fight does not close the key screen")
	var until: int = Time.get_ticks_msec() + KeyFoundScreen.TAP_GUARD_MS + 50
	while Time.get_ticks_msec() < until:
		await process_frame
	button.pressed.emit()
	await process_frame
	_check(run.get(&"_key_screen") == null and run.get(&"_is_game_over") == false, "closing the key screen resumes the run")
	_check(run.get(&"_summary_screen") == null, "no end-of-run summary after a key")
	var reward: Node = run.get(&"_reward_screen")
	_check(reward != null and reward.visible, "the floor's reward follows the key")
	_check(run.call(&"_try_award_key", 2) == false, "no second key")
	paused = false
	run.free()
	game.set(&"start_stage", 1)
	RunMap.auto_pick = false


func _has_key_screen(run: Node) -> bool:
	for child: Node in run.get_children():
		if child is KeyFoundScreen:
			return true
	return false


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)
