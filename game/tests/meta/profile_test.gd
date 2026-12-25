extends SceneTree
## Profile autoload and milestone engine: stats, milestones granted once with
## unlocks and cores, save/load, backup fallback, migration, reset, the notice,
## the real catalog and RunTracker counting a run.
## Run: godot --headless --path game -s res://tests/meta/profile_test.gd

const PROFILE_SCRIPT: String = "res://autoload/profile.gd"
const CATALOG_PATH: String = "res://data/meta/milestone_catalog.tres"
const TEST_PATH: String = "user://profile_test.json"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean()
	_test_engine()
	_test_save_load()
	_test_backup_and_migration()
	await _test_notice()
	_test_catalog()
	await _test_run_tracker()
	await _test_options_reset()
	_clean()
	if _failures == 0:
		print("profile_test: OK")
	quit(1 if _failures > 0 else 0)


func _test_engine() -> void:
	var profile: Node = _new_profile(_test_catalog_resource())
	var reached: Array[String] = []
	profile.milestone_reached.connect(func(m: Variant) -> void: reached.append(String(m.id)))
	profile.add_stat(&"bosses_killed")
	_check(profile.get_stat(&"bosses_killed") == 1, "stat counts")
	_check(profile.has_milestone(&"boss_one"), "milestone reached when its stat hits the target")
	_check(profile.is_unlocked("key:stage_2"), "milestone unlocks its ids")
	_check(profile.get_unlocks("key:") == ["key:stage_2"], "unlocks filter by prefix")
	_check(profile.get_cores() == 5, "milestone gives cores")
	profile.add_stat(&"bosses_killed")
	_check(reached.count("boss_one") == 1, "a milestone is granted only once")
	_check(profile.get_cores() == 5, "cores are not granted twice")
	profile.add_stat(&"enemies_killed", 9)
	_check(not profile.has_milestone(&"both"), "AllConditions waits for every part")
	profile.add_stat(&"enemies_killed")
	_check(profile.has_milestone(&"both"), "AllConditions met when every part is")
	profile.set_stat_max(&"best_floor", 4)
	profile.set_stat_max(&"best_floor", 2)
	_check(profile.get_stat(&"best_floor") == 4, "set_stat_max keeps the highest")
	_check(not profile.spend_cores(6) and profile.spend_cores(5) and profile.get_cores() == 0, "spend_cores")
	_check(FileAccess.file_exists(TEST_PATH), "reaching a milestone saves the profile")
	profile.free()


func _test_save_load() -> void:
	var profile: Node = _new_profile(_test_catalog_resource())
	profile.load_profile()
	_check(profile.get_stat(&"enemies_killed") == 10, "stats survive a reload")
	_check(profile.has_milestone(&"boss_one") and profile.is_unlocked("key:stage_2"), "milestones and unlocks survive a reload")
	_check(profile.get_reached_milestones().size() == 2, "reached milestones listed")
	profile.reset()
	_check(profile.get_stat(&"enemies_killed") == 0 and not profile.has_milestone(&"boss_one"), "reset wipes progress")
	profile.load_profile()
	_check(profile.get_unlocks().is_empty(), "reset is saved")
	profile.free()


func _test_backup_and_migration() -> void:
	var profile: Node = _new_profile(null)
	profile.add_stat(&"runs_started", 3)
	profile.save_profile()
	profile.add_stat(&"runs_started")
	profile.save_profile()  # .bak now holds runs_started = 3
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("{ broken json")
	file.close()
	profile.load_profile()
	_check(profile.get_stat(&"runs_started") == 3, "a broken save falls back to the .bak")
	file = FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"stats": {"runs_started": 7}}))
	file.close()
	profile.load_profile()
	_check(profile.get_stat(&"runs_started") == 7, "a save without version (0) is migrated")
	profile.free()
	_clean()


func _test_notice() -> void:
	var profile: Node = _new_profile(_test_catalog_resource())
	profile.show_notices = true
	profile.add_stat(&"bosses_killed")
	var notice: MilestoneNotice = null
	for child: Node in profile.get_children():
		if child is MilestoneNotice:
			notice = child
	_check(notice != null and notice.get_pending_count() == 1, "reaching a milestone shows a notice")
	await _wait(0.6)
	var view: Vector2 = root.get_visible_rect().size
	var banner: Rect2 = notice.get_banner_rect()
	_check(notice.is_banner_visible() and banner.position.x > view.x * 0.5 and banner.position.y > view.y * 0.5
			and Rect2(Vector2.ZERO, view).encloses(banner), "the notice sits in the bottom right corner %s" % banner)
	var screen := Node.new()
	root.add_child(screen)
	screen.add_to_group(MilestoneNotice.WAIT_GROUP)
	await _wait(0.05)
	_check(not notice.is_banner_visible() and notice.get_pending_count() == 1, "it waits while a choice is open")
	screen.remove_from_group(MilestoneNotice.WAIT_GROUP)
	await _wait(0.05)
	_check(notice.is_banner_visible(), "and comes back after it")
	screen.add_to_group(MilestoneNotice.MUTE_GROUP)
	await _wait(0.05)
	_check(not notice.is_banner_visible() and notice.get_pending_count() == 0, "the final report drops it")
	screen.free()
	profile.free()
	_clean()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
	await process_frame


func _test_catalog() -> void:
	var catalog: Variant = load(CATALOG_PATH)
	_check(catalog != null and catalog.milestones.size() > 0, "milestone catalog loads")
	var ids: Array[StringName] = []
	for milestone: Variant in catalog.milestones:
		_check(milestone.id != &"" and not ids.has(milestone.id), "milestone id unique: %s" % milestone.id)
		_check(milestone.condition != null and not milestone.title.is_empty(), "%s has a condition and a title" % milestone.id)
		ids.append(milestone.id)


func _test_run_tracker() -> void:
	var profile: Node = root.get_node_or_null(^"Profile")
	_check(profile != null, "Profile autoload is registered")
	if profile == null:
		return
	profile.file_path = TEST_PATH
	profile.show_notices = false
	profile.load_profile()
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
	_check(profile.get_stat(ProfileStats.RUNS_STARTED) == 1, "tracker counts the run")
	spawner.enemy_died.emit(null, Vector2.ZERO, true)
	spawner.enemy_died.emit(null, Vector2.ZERO, false)
	_check(profile.get_stat(ProfileStats.ENEMIES_KILLED) == 1, "only the player's kills count")
	var boss := BossData.new()
	boss.id = &"fortress"
	spawner.boss_defeated.emit(boss, Vector2.ZERO)
	spawner.boss_defeated.emit(boss, Vector2.ZERO)
	_check(profile.get_stat(ProfileStats.stage_boss(1)) == 1 and profile.get_stat(ProfileStats.stage_boss(2)) == 1,
			"the n-th boss of a run closes stage n")
	_check(profile.get_stat(ProfileStats.boss(&"fortress")) == 2, "kills per boss")
	_check(profile.has_milestone(&"first_boss"), "real catalog: first boss milestone")
	player.died.emit()
	player.died.emit()
	_check(profile.get_stat(ProfileStats.RUNS_FINISHED) == 1, "a run finishes once")
	_check(profile.has_milestone(&"first_run"), "real catalog: first run milestone")
	world.free()
	profile.reset()
	profile.file_path = profile.DEFAULT_PATH
	profile.load_profile()


func _test_options_reset() -> void:
	var profile: Node = root.get_node_or_null(^"Profile")
	if profile == null:
		return
	profile.file_path = TEST_PATH
	profile.show_notices = false
	profile.load_profile()
	profile.add_stat(&"runs_started", 2)
	var menu: OptionsMenu = (load("res://ui/menus/options/options_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.open()
	_check(menu.reset_button.visible, "options show the reset button outside a run")
	menu.reset_button.pressed.emit()
	_check(profile.get_stat(&"runs_started") == 2, "first press only asks for confirmation")
	menu.reset_button.pressed.emit()
	_check(profile.get_stat(&"runs_started") == 0 and menu.reset_button.disabled, "second press wipes the progress")
	menu.free()
	profile.file_path = profile.DEFAULT_PATH
	profile.load_profile()


func _test_catalog_resource() -> MilestoneCatalog:
	var catalog := MilestoneCatalog.new()
	var boss_one := MilestoneData.new()
	boss_one.id = &"boss_one"
	boss_one.title = "Jefe"
	boss_one.condition = _stat(&"bosses_killed", 1)
	boss_one.unlocks = PackedStringArray(["key:stage_2"])
	boss_one.cores = 5
	var both := MilestoneData.new()
	both.id = &"both"
	both.title = "Ambos"
	var all := AllConditions.new()
	all.conditions = [_stat(&"bosses_killed", 2), _stat(&"enemies_killed", 10)]
	both.condition = all
	catalog.milestones = [boss_one, both]
	return catalog


func _stat(stat: StringName, target: int) -> StatCondition:
	var condition := StatCondition.new()
	condition.stat = stat
	condition.target = target
	return condition


func _new_profile(catalog: MilestoneCatalog) -> Node:
	var profile: Node = (load(PROFILE_SCRIPT) as GDScript).new()
	profile.file_path = TEST_PATH
	profile.catalog = catalog if catalog != null else MilestoneCatalog.new()
	profile.show_notices = false
	root.add_child(profile)  # _ready loads TEST_PATH
	return profile


func _clean() -> void:
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
