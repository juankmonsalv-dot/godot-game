extends SceneTree
## Codex: the catalog (enemies, bosses, items, ships), seen marks in the
## profile, RunTracker marking items as seen, and the menu's Codex beacon
## opening CodexScreen with silhouettes ("???") for unseen entries.
## Run: godot --headless --path game -s res://tests/meta/codex_test.gd

const TEST_PATH: String = "user://codex_test.json"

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
	await _test_tracker(profile)
	await _test_screen(profile)
	profile.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH + ".bak"))
	_finish()


func _test_catalog(profile: Node) -> void:
	var enemies: Array[Dictionary] = CodexCatalog.get_entries(CodexCatalog.ENEMY)
	_check(enemies.size() == ShipDesigns.ENEMY_IDS.size(), "every enemy is in the codex (%d)" % enemies.size())
	_check(enemies[0]["name"] != "" and enemies[0]["resource"] is EnemyData, "enemy entries have a name and data")
	_check(CodexCatalog.get_entries(CodexCatalog.BOSS).size() == ShipDesigns.BOSS_IDS.size(), "every boss is in the codex")
	_check(CodexCatalog.get_entries(CodexCatalog.ITEM).size() > 50, "items are in the codex")
	_check(CodexCatalog.get_entries(CodexCatalog.SHIP).size() >= 4, "ships are in the codex")
	_check(CodexCatalog.progress(profile, CodexCatalog.ENEMY).x == 0, "nothing seen at first")
	_check(CodexCatalog.is_seen(profile, CodexCatalog.SHIP, &"fighter"), "ships are always known")
	CodexCatalog.mark_seen(profile, CodexCatalog.ENEMY, &"chaser")
	_check(CodexCatalog.is_seen(profile, CodexCatalog.ENEMY, &"chaser"), "mark_seen marks an enemy")
	_check(CodexCatalog.progress(profile, CodexCatalog.ENEMY).x == 1, "progress counts it")
	_check(CodexCatalog.is_new(profile, CodexCatalog.ENEMY, &"chaser"), "a seen entry starts as new")
	_check(CodexCatalog.mastery(CodexCatalog.ENEMY, 4) == 0 and CodexCatalog.mastery(CodexCatalog.ENEMY, 50) == 3, "mastery marks")
	for kind: StringName in [CodexCatalog.ENEMY, CodexCatalog.BOSS, CodexCatalog.SHIP]:
		for entry: Dictionary in CodexCatalog.get_entries(kind):
			var notes: Array = CodexNotes.plan(entry)
			_check(notes.size() >= 3 and notes.size() <= 4, "%s has a technical plan" % entry["id"])
			for note: Array in notes:
				_check(CodexPlan.SPOTS.has(note[2]) and note[0] != "" and note[1] != "", "%s: complete note" % entry["id"])
			if kind != CodexCatalog.SHIP:
				_check(CodexNotes.texts(entry["id"], entry["resource"] as EnemyData)[1] != "", "%s has a tip" % entry["id"])


func _test_tracker(profile: Node) -> void:
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	run.get_node(^"EventDirector").set(&"event_chance", 0.0)
	run.get_node(^"DecisionDirector").set(&"chance", 0.0)
	root.add_child(run)
	await process_frame
	var items: Array[Dictionary] = CodexCatalog.get_entries(CodexCatalog.ITEM)
	var offered: ItemData = items[0]["resource"]
	var taken: ItemData = items[1]["resource"]
	var list: Array[ItemData] = [offered]
	(run.get_node(^"ItemOffer") as ItemOffer).offered.emit(list)
	(run.get_node(^"ItemInventory") as ItemInventory).item_added.emit(taken)
	_check(CodexCatalog.is_seen(profile, CodexCatalog.ITEM, offered.id), "an offered item is seen")
	_check(CodexCatalog.is_seen(profile, CodexCatalog.ITEM, taken.id), "a taken item is seen")
	_check(profile.get_stat(ProfileStats.item_taken(taken.id)) == 1, "item taken count")
	var chaser: EnemyData = load("res://data/enemies/chaser.tres")
	(run.get_node(^"WaveSpawner") as WaveSpawner).enemy_died.emit(chaser, Vector2.ZERO, true)
	_check(profile.get_stat(ProfileStats.enemy_kills(&"chaser")) == 1, "kills per enemy")
	run.free()


func _test_screen(_profile: Node) -> void:
	var menu: Control = (load("res://ui/menus/main_menu/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	var button: Button = menu.get_node(^"%CodexButton")
	_check(button != null, "the menu has a Codex beacon")
	button.pressed.emit()
	await process_frame
	var codex: CodexScreen = menu.get_node_or_null(^"CodexScreen") as CodexScreen
	_check(codex != null and codex.visible, "the beacon opens the codex")
	if codex == null:
		menu.free()
		return
	var tiles: Array[Button] = codex.get_tiles()
	_check(tiles.size() == ShipDesigns.ENEMY_IDS.size(), "enemy tab shows every enemy")
	var names: Dictionary = {}
	for tile: Button in tiles:
		names[(tile as CodexTile).entry["id"]] = tile.tooltip_text
	_check(names[&"chaser"] == "Perseguidor", "a seen enemy shows its name")
	_check(names[&"carrier"] == "???", "an unseen enemy is ???")
	codex.only_missing = true
	codex.show_kind(CodexCatalog.ENEMY)
	_check(codex.get_tiles().size() == tiles.size() - 1, "only what is missing hides the seen one")
	codex.only_missing = false
	codex.open_entry(&"chaser")
	await process_frame
	await process_frame
	_check(codex.get_detail_name() == "Perseguidor", "open_entry selects the entry")
	_check(not CodexCatalog.is_new(_profile, CodexCatalog.ENEMY, &"chaser"), "opening its page clears the new mark")
	codex.open_plan()
	_check(codex.is_plan_open(), "the plan button opens the technical plan")
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	root.push_input(cancel)
	_check(not codex.is_plan_open() and codex.visible, "Esc in the plan goes back to the codex")
	codex.show_kind(CodexCatalog.CARD)
	_check(codex.get_tiles().size() == CodexCatalog.get_entries(CodexCatalog.CARD).size(), "cards have their tab")
	codex.show_kind(CodexCatalog.SHIP)
	await process_frame
	codex.get_tiles()[0].focus_entered.emit()
	_check(codex.get_detail_name() != "???", "ships show their records")
	codex.close()
	_check(not codex.visible, "the codex closes")
	menu.free()


func _finish() -> void:
	if _failures == 0:
		print("codex_test: OK")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)
