extends SceneTree
## End-of-run summary: RunTracker fills RunSummary (kills, damage, loot, cards,
## items, time), death opens RunSummaryScreen over the frozen arena, and each
## ship keeps its records (only beaten values are marked).
## Run: godot --headless --path game -s res://tests/meta/run_summary_test.gd

const TEST_PATH: String = "user://run_summary_test.json"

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
	RunMap.auto_pick = true
	var game: Node = root.get_node(^"Game")
	if game.get(&"selected_ship") == null:
		game.set(&"selected_ship", load("res://data/ships/fighter.tres"))
	var first: RunSummary = await _play_run(3, 40)
	_check(first.kills == 3, "kills counted (%d)" % first.kills)
	_check(first.damage_dealt == 40, "damage dealt counted (%d)" % first.damage_dealt)
	_check(first.damage_taken > 0, "damage taken counted")
	_check(first.money_earned >= 50 and first.minerals_earned >= 4, "loot earned counted")
	_check(first.cards_played == 1, "cards played counted")
	_check(first.time > 0.0 and first.time_text().length() == 5, "run time")
	_check(first.reason == RunSummary.Reason.DEATH, "death reason")
	_check(first.floor_numbers.size() >= 1 and _sum(first.floor_kills) == 3, "kills logged per floor")
	_check(_sum(first.floor_damage_dealt) == 40 and _sum(first.floor_damage_taken) == first.damage_taken, "damage logged per floor")
	_check(first.kills_by_enemy == {&"chaser": 3} and first.top_kills(1)[0][0] == &"chaser", "kills counted per enemy")
	_check(first.killer == &"wraith", "the last blow is attributed (%s)" % first.killer)
	_check(profile.get_stat(ProfileStats.killed_by(&"wraith")) == 1, "killed_by saved")
	_check(first.best_hit == 40, "biggest hit")
	_check(first.floor_themes.size() == first.floor_numbers.size() and first.floor_items.size() == first.floor_numbers.size(), "one theme and item list per floor")
	_check(first.score() > 0 and RunSummary.rank_for(0) == "D" and RunSummary.rank_for(999999) == "S", "score and rank")
	_check(first.is_record(RunSummary.KILLS) and first.is_record(RunSummary.DAMAGE), "first run sets records")
	var ship: ShipData = root.get_node(^"Game").get(&"selected_ship") as ShipData
	if ship != null:
		_check(profile.get_stat(ProfileStats.ship_best(ship.id, RunSummary.KILLS)) == 3, "ship's best kills saved")
	var second: RunSummary = await _play_run(1, 100)
	_check(not second.is_record(RunSummary.KILLS), "fewer kills is no record")
	_check(second.is_record(RunSummary.DAMAGE), "more damage is a record")
	_check(second.best_before(RunSummary.KILLS) == 3 and second.best_before(RunSummary.DAMAGE) == 40, "previous records kept for the report")
	RunMap.auto_pick = false
	game.set(&"selected_ship", null)
	profile.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH + ".bak"))
	_finish()


func _play_run(kills: int, damage: int) -> RunSummary:
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	run.get_node(^"EventDirector").set(&"event_chance", 0.0)
	run.get_node(^"DecisionDirector").set(&"chance", 0.0)
	root.add_child(run)
	for i: int in 3:
		await process_frame
	var spawner: WaveSpawner = run.get_node(^"WaveSpawner")
	var tracker: RunTracker = run.get_node(^"RunTracker")
	for i: int in kills:
		spawner.enemy_died.emit(load("res://data/enemies/chaser.tres"), Vector2.ZERO, true)
	spawner.enemy_died.emit(null, Vector2.ZERO, false)
	tracker.call(&"_add_damage", damage)
	root.get_node(^"GameState").call(&"add_loot", 50, 4)
	(run.get_node(^"CardHand") as CardHand).card_played.emit(null, 0)
	var player: Player = run.get_node(^"Player")
	player.set(&"_invulnerable_left", 0.0)
	player.take_damage(1)
	player.set(&"_invulnerable_left", 0.0)
	# A real bullet deals the last blow, so its shooter must reach the summary.
	var pool: EnemyProjectilePool = get_first_node_in_group(EnemyProjectilePool.GROUP) as EnemyProjectilePool
	pool.fire(player.global_position + Vector2(60.0, 0.0), Vector2.LEFT, 600.0, 999, 2.0, Color.RED, true, &"wraith")
	for i: int in 60:
		if player.is_dead:
			break
		await physics_frame
	await process_frame
	var screen: RunSummaryScreen = null
	for child: Node in run.get_children():
		if child is RunSummaryScreen:
			screen = child
	_check(screen != null and screen.is_open(), "death opens the summary")
	if screen != null:
		screen.open_map()
		_check(screen.is_map_open(), "the map button opens the flight map")
		var cancel := InputEventAction.new()
		cancel.action = &"ui_cancel"
		cancel.pressed = true
		root.push_input(cancel)
		_check(not screen.is_map_open() and screen.is_open(), "Esc in the map goes back to the report")
	var summary: RunSummary = tracker.summary
	run.free()
	return summary


func _sum(values: PackedInt32Array) -> int:
	var total: int = 0
	for v: int in values:
		total += v
	return total


func _finish() -> void:
	if _failures == 0:
		print("run_summary_test: OK")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)
