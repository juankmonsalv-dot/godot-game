extends SceneTree
## Debug panel of the Test button: catalogs read from data/, tabs filled,
## and every tool works on the run (items, cards, cheats, enemies, squads,
## bosses, events, floors). Leaving test mode puts speed and hitboxes back.
## Exits with code 1 if something breaks.
## Run: godot --headless --path game -s res://tests/debug_panel/debug_panel_test.gd

const TIMEOUT_FRAMES: int = 600

var _failed: bool = false


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	# A script error stops the coroutine: fail instead of hanging.
	create_timer(120.0, true, false, true).timeout.connect(func() -> void:
		push_error("debug_panel_test: timed out")
		quit(1))
	_run.call_deferred()


func _run() -> void:
	var game: Node = root.get_node("Game")
	var config := TestLaunchConfig.new()
	config.scene_path = "res://levels/run/run.tscn"
	game.set("test_config", config)
	game.call("start_test")
	await _frames(5)
	var panel: DebugPanel = game.get_node_or_null("DebugPanel") as DebugPanel
	_check(panel != null, "no debug panel in test mode")
	if panel == null:
		return _finish()
	var tools: DebugRunTools = panel.tools
	var run: Node = current_scene
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var player: Player = run.get_node("Player")
	await _until(func() -> bool: return spawner.is_running)
	# No random decision screens in the way (they pause the game).
	if tools.get_decisions() != null:
		tools.get_decisions().set(&"chance", 0.0)

	# Catalogs: everything under data/ by class.
	for class_name_: StringName in [&"ItemData", &"CardData", &"EventData", &"EnemyData",
			&"SquadData", &"BossData", &"WaveData"]:
		_check(not panel.catalog.get_all(class_name_).is_empty(), "catalog has no %s" % class_name_)
	for title: String in ["Objetos", "Cartas", "Eventos", "Enemigos", "Pisos", "Temáticas"]:
		var tab: DebugListTab = panel.get_list_tab(title)
		_check(tab != null and tab.get_entry_count() > 0, "tab %s is empty" % title)
	var item_count: int = panel.catalog.get_all(&"ItemData").size()
	_check(panel.get_list_tab("Objetos").get_entry_count() == item_count, "items tab misses items")
	_check(DebugCatalog.get_enum_name(panel.catalog.get_all(&"ItemData")[0], &"rarity", "Rarity") != "",
			"no rarity name")

	# Items and cards.
	var items_tab: DebugListTab = panel.get_list_tab("Objetos")
	var inventory: ItemInventory = run.get_node("ItemInventory")
	var owned: int = inventory.items.size()
	var first_item: ItemData = panel.catalog.get_all(&"ItemData")[0] as ItemData
	_check(items_tab.select_matching(String(first_item.id)), "search did not find the item")
	items_tab._run(0)
	_check(inventory.items.size() == owned + 1, "give item did not add it")
	_check(tools.owns_item(first_item), "given item not owned")
	tools.give_random_items(panel.catalog.get_all(&"ItemData"), 2)
	_check(inventory.items.size() == owned + 3, "random items not given")
	var hand: CardHand = run.get_node("CardHand")
	var card: CardData = panel.catalog.get_all(&"CardData")[0] as CardData
	var collection: int = hand.collection.size()
	tools.give_card(card, true)
	_check(hand.collection.size() == collection + 1, "card not added to the deck")
	_check(not hand.hand.is_empty() and hand.hand[0] == card, "card not put in hand")
	tools.fill_energy()
	_check(is_equal_approx(hand.energy, hand.max_energy), "energy not full")

	# Ship.
	tools.invincible = true
	var hp: int = player.hp
	player.take_damage(3)
	_check(player.hp == hp, "invincible ship took damage")
	tools.invincible = false
	_check(not player.damage_filters.has(tools._guard), "invincible filter stayed")
	player.take_damage(1)
	tools.heal_full()
	_check(player.hp == player.max_hp, "heal did not fill the hull")

	# Empty arena, enemies, squads, kill all.
	tools.empty_arena()
	_check(spawner.is_running and spawner.alive_count == 0, "empty arena did not start")
	var enemy: EnemyData = panel.catalog.get_all(&"EnemyData")[0] as EnemyData
	tools.spawn_enemies(enemy, 3)
	_check(spawner.alive_count == 3, "spawn enemies: %d alive" % spawner.alive_count)
	var squad: SquadData = panel.catalog.get_all(&"SquadData")[0] as SquadData
	tools.spawn_squads(squad, 1)
	_check(spawner.alive_count == 3 + squad.get_size(), "squad not spawned")
	tools.kill_all_enemies()
	await _frames(2)
	_check(spawner.is_running, "empty arena ended by itself")
	tools.skip_wave()
	_check(not spawner.is_running, "skip wave did not end it")

	# Floors: jump to 5, the run plays its fifth wave.
	var floors: Array[WaveData] = tools.get_run_floors()
	_check(floors.size() >= 5, "run has no floors")
	tools.go_to_floor(5)
	_check(int(root.get_node("GameState").get("floor_number")) == 5, "floor not set")
	_check(not paused, "jump left the game paused")
	await _until(func() -> bool: return spawner.is_running)
	_check(spawner.current_wave == floors[4] or tools.get_events().current_data != null,
			"floor 5 did not start its wave")

	# Bosses.
	var boss: BossData = panel.catalog.get_all(&"BossData")[0] as BossData
	tools.fight_boss(boss)
	await _until(func() -> bool: return spawner.current_boss != null)
	_check(spawner.current_boss != null and spawner.current_boss.data == boss, "boss did not appear")

	# Events: start one now and pin one.
	var event: EventData = panel.catalog.get_all(&"EventData")[0] as EventData
	tools.start_event_now(event)
	_check(tools.get_events().current_data == event, "event did not start")
	tools.force_event(event)
	_check(tools.get_events().forced_event == event, "event not pinned")
	tools.force_event(null)
	# Decision events (DecisionDirector), matched by class name.
	var decisions: Array[Resource] = panel.catalog.get_all(&"DecisionEventData")
	if not decisions.is_empty() and tools.get_decisions() != null:
		tools.force_decision(decisions[0])
		_check(tools.get_decisions().get(&"forced_event") == decisions[0], "decision not pinned")
		tools.force_decision(null)

	# A wave from the catalog.
	var wave: WaveData = panel.catalog.get_all(&"WaveData")[0] as WaveData
	tools.play_wave(wave)
	_check(spawner.current_wave == wave, "wave did not play")

	# Hold floor: killing everything does not end it.
	tools.hold_floor = true
	tools.update()
	tools.kill_all_enemies()
	await _frames(3)
	_check(spawner.is_running, "held floor ended")
	tools.hold_floor = false

	# Modifiers: sliders reach DifficultyModifiers, the ship, the arena and obstacles.
	var modifiers: DebugModifiersTab = panel.get_modifiers_tab()
	_check(modifiers != null and modifiers.get_parent() == panel._tabs, "no Modificadores tab")
	modifiers._sliders[0].value = 1.0
	_check(is_equal_approx(DifficultyModifiers.predictive_chance, 1.0), "predictive slider did nothing")
	modifiers._curve_check.button_pressed = true
	_check(DifficultyModifiers.use_floor_curve, "floor curve check did nothing")
	var base_speed: float = tools.get_player().move_speed
	modifiers._set_ship_speed(0.5)
	_check(is_equal_approx(tools.get_player().move_speed, base_speed * 0.5), "ship speed slider did nothing")
	modifiers._set_ship_speed(1.0)
	_check(is_equal_approx(tools.get_player().move_speed, base_speed), "ship speed not restored")
	modifiers._set_arena_size(1200.0)
	var arena: Arena = run.get_node("Arena")
	_check(arena.size.is_equal_approx(Vector2(1200.0, 1200.0)), "arena size slider did nothing")
	tools.go_to_floor(2)
	await _until(func() -> bool: return tools.get_spawner().is_running)
	modifiers._set_obstacle_count(12)
	_check(modifiers.get_obstacle_field() != null and modifiers.get_obstacle_field().get_count() > 0,
			"no obstacles while fighting")

	# Speed and hitboxes go back when the panel leaves.
	panel._cycle_time_scale()
	_check(Engine.time_scale != 1.0, "speed did not change")
	panel._toggle_hitboxes()
	_check(debug_collisions_hint, "hitboxes not on")
	panel._toggle_overlay()
	_check(not panel._overlay.build_text().is_empty(), "overlay text empty")
	game.call("change_screen", "main_menu")
	await _frames(3)
	_check(game.get_node_or_null("DebugPanel") == null, "panel stayed after test mode")
	_check(Engine.time_scale == 1.0, "speed not restored")
	_check(not debug_collisions_hint, "hitboxes not restored")
	_check(not DifficultyModifiers.use_floor_curve and DifficultyModifiers.predictive_chance == 0.0,
			"difficulty modifiers not reset")
	_finish()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _until(condition: Callable) -> void:
	for i: int in TIMEOUT_FRAMES:
		if condition.call():
			return
		await process_frame


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		push_error("debug_panel_test: " + message)


func _finish() -> void:
	if _failed:
		quit(1)
	else:
		print("debug_panel_test: OK")
		quit(0)
