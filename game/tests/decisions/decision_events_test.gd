extends SceneTree
## Automatic checks for the decision events (narrative events between floors):
## catalog, costs, outcomes, lasting conditions on the next floors and the
## screen flow inside the real run scene.
## Run: godot --headless --path game -s res://tests/decisions/decision_events_test.gd
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"
const POOL_PATH: String = "res://data/decisions/decision_pool.tres"
const DECISIONS_DIR: String = "res://data/decisions/"

var _failures: int = 0
var _run: Node
## Typed as Node: DecisionDirector pulls in classes that use autoloads by name.
var _director: Node
var _player: Player
var _state: Node


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	_start.call_deferred()


func _start() -> void:
	_test_catalog()
	await _load_run()
	_test_block_reasons()
	_test_buy_item()
	_test_haggle_outcomes()
	_test_steal_lasts_two_floors()
	_test_bounty_contract_loot()
	_test_curse_is_permanent()
	_test_double_or_nothing()
	_test_guardian_drones_squads()
	_test_rogue_ai_energy()
	_test_void_altar_hull()
	_test_every_choice_resolves()
	await _test_screen_flow()
	await _test_condition_list_toggle()
	await _test_illustrations()
	print("Decision events: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _event(id: String) -> DecisionEventData:
	return load(DECISIONS_DIR + id + ".tres") as DecisionEventData


func _load_run() -> void:
	_run = (load(RUN_SCENE) as PackedScene).instantiate()
	root.add_child(_run)
	current_scene = _run
	_director = _run.get_node(^"DecisionDirector")
	_player = _run.get_node(^"Player")
	_player.invulnerability_time = 9999.0
	_state = root.get_node(^"GameState")
	await process_frame
	# Keep the floor-1 wave from ending the run while the checks run.
	_run.get_node(^"WaveSpawner").call(&"stop_wave")


## Fresh state for one check: money, full hull, no conditions.
func _reset(money: int) -> void:
	_director.call(&"reset")
	_state.call(&"add_loot", money - int(_state.get(&"money")), 0)
	_player.max_hp = 5 * Balance.HULL_UNIT
	_player.heal(9999)


func _money() -> int:
	return int(_state.get(&"money"))


## Resolves `choice` forcing outcome `outcome_index` (weights set to 0 elsewhere).
func _resolve_forced(event: DecisionEventData, choice: int, outcome_index: int) -> String:
	var copy: DecisionEventData = event.duplicate(true)
	var outcomes: Array[DecisionOutcome] = copy.choices[choice].outcomes
	for i: int in outcomes.size():
		outcomes[i].weight = 1.0 if i == outcome_index else 0.0
	return _director.call(&"resolve", copy, choice)


func _test_catalog() -> void:
	var pool: DecisionPool = load(POOL_PATH)
	_check(pool != null and pool.events.size() == 14, "catalog: 14 decision events")
	var ids: Array[StringName] = []
	var valid: bool = true
	for event: DecisionEventData in pool.events:
		if event == null or ids.has(event.id) or event.choices.size() < 2 or event.choices.size() > 4:
			valid = false
			continue
		ids.append(event.id)
		for choice: DecisionChoice in event.choices:
			if choice.outcomes.is_empty() or choice.label == "":
				valid = false
	_check(valid, "catalog: unique ids, 2-4 choices, every choice has an outcome")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_check(pool.pick(1, rng) == null, "catalog: nothing before floor 2")
	var seen: Array[StringName] = []
	for i: int in 12:
		var picked: DecisionEventData = pool.pick(20, rng, seen)
		if picked != null:
			seen.append(picked.id)
	_check(seen.size() == 12 and pool.pick(20, rng, seen) == null, "catalog: an event is not repeated in a run")


func _test_block_reasons() -> void:
	var market: DecisionEventData = _event("black_market")
	_check(market.choices[0].get_block_reason(59, 5) != "", "costs: buying for 60 needs 60 money")
	_check(market.choices[0].get_block_reason(60, 5) == "", "costs: 60 money is enough")
	var altar: DecisionEventData = _event("void_altar")
	_check(altar.choices[0].get_block_reason(0, 1) != "", "costs: cannot give the last point of max hull")


func _test_buy_item() -> void:
	_reset(100)
	var inventory: ItemInventory = _run.get_node(^"ItemInventory")
	var items_before: int = inventory.items.size()
	_director.call(&"resolve", _event("black_market"), 0)
	_check(_money() == 40, "merchant: paying costs 60")
	_check(inventory.items.size() == items_before + 1, "merchant: paying gives an item")


func _test_haggle_outcomes() -> void:
	var market: DecisionEventData = _event("black_market")
	_reset(100)
	_resolve_forced(market, 1, 0)
	_check(_money() == 70, "haggle: good deal costs 30")
	_reset(100)
	_resolve_forced(market, 1, 1)
	_check(_money() == 100, "haggle: offended merchant takes nothing")
	_check(int(_director.call(&"get_floors_left", &"offended_escort")) == 1, "haggle: offended escort for 1 floor")
	var wave: WaveData = load("res://data/waves/floor_03.tres")
	var modified: WaveData = _director.call(&"apply_to_wave", wave)
	_check(modified != wave and is_equal_approx(modified.enemy_damage_multiplier, wave.enemy_damage_multiplier * 1.3),
			"haggle: next floor enemies hit 30 % harder (on a copy)")
	_director.call(&"end_floor", null)
	_check(int(_director.call(&"get_floors_left", &"offended_escort")) == -1, "haggle: escort gone after the floor")
	_check(_director.call(&"apply_to_wave", wave) == wave, "haggle: later floors untouched")


func _test_steal_lasts_two_floors() -> void:
	_reset(0)
	_director.call(&"resolve", _event("black_market"), 2)
	_check(int(_director.call(&"get_floors_left", &"bounty_on_you")) == 2, "steal: bounty hunters for 2 floors")
	_director.call(&"end_floor", null)
	_check(int(_director.call(&"get_floors_left", &"bounty_on_you")) == 1, "steal: 1 floor left after the first")
	_director.call(&"end_floor", null)
	_check(int(_director.call(&"get_floors_left", &"bounty_on_you")) == -1, "steal: gone after 2 floors")


func _test_bounty_contract_loot() -> void:
	_reset(0)
	_director.call(&"resolve", _event("bounty_contract"), 0)
	var event_reward := EventReward.new()
	event_reward.loot_multiplier = 2.0
	var reward: EventReward = _director.call(&"end_floor", event_reward)
	_check(reward != null and is_equal_approx(reward.loot_multiplier, 5.0), "contract: loot ×2.5 stacks with an event reward")
	_director.call(&"resolve", _event("pirate_toll"), 2)
	reward = _director.call(&"end_floor", null)
	_check(reward != null and reward.bonus_items == 1 and reward.bonus_item_min_rarity == ItemData.Rarity.KEY,
			"captain duel: one extra rare item in the offer")


func _test_curse_is_permanent() -> void:
	_reset(0)
	var speed: float = _player.attack_speed
	_resolve_forced(_event("drifting_pod"), 0, 1)
	_check(is_equal_approx(_player.attack_speed, speed * 0.85), "pod: parasite takes 15 % fire rate")
	for i: int in 5:
		_director.call(&"end_floor", null)
	_check(int(_director.call(&"get_floors_left", &"parasite")) == 0, "pod: parasite stays the whole run")
	_player.attack_speed = speed


func _test_double_or_nothing() -> void:
	var casino: DecisionEventData = _event("orbital_casino")
	_reset(80)
	_resolve_forced(casino, 1, 0)
	_check(_money() == 160, "casino: double")
	_resolve_forced(casino, 1, 1)
	_check(_money() == 0, "casino: nothing")
	_check(casino.choices[1].get_block_reason(0, 5) != "", "casino: no bet without money")


func _test_guardian_drones_squads() -> void:
	_reset(0)
	var spawner: WaveSpawner = _run.get_node(^"WaveSpawner")
	var before: float = spawner.extra_squad_chance
	_resolve_forced(_event("ship_graveyard"), 1, 1)
	_director.call(&"apply_to_wave", load("res://data/waves/floor_03.tres"))
	_check(spawner.extra_squad_chance > before, "graveyard: drones add squads on the next floor")
	_director.call(&"end_floor", null)
	_check(is_equal_approx(spawner.extra_squad_chance, before), "graveyard: squad chance restored after the floor")


func _test_rogue_ai_energy() -> void:
	_reset(0)
	var hand: CardHand = _run.get_node(^"CardHand")
	var cards_before: int = hand.collection.size()
	var starting: float = hand.starting_energy
	_director.call(&"resolve", _event("rogue_ai"), 0)
	_check(hand.collection.size() == cards_before + 1, "rogue AI: one card added")
	_check(hand.starting_energy == 0.0, "rogue AI: floors start with 0 energy")
	hand.starting_energy = starting
	var max_energy: float = hand.max_energy
	_director.call(&"resolve", _event("overloaded_reactor"), 1)
	_check(is_equal_approx(hand.max_energy, max_energy + 1.0), "reactor purge: +1 max energy")
	hand.max_energy = max_energy


func _test_void_altar_hull() -> void:
	_reset(0)
	var inventory: ItemInventory = _run.get_node(^"ItemInventory")
	var items_before: int = inventory.items.size()
	_director.call(&"resolve", _event("void_altar"), 0)
	_check(_player.max_hp == 4 * Balance.HULL_UNIT, "altar: costs one block of max hull")
	_check(inventory.items.size() == items_before + 1, "altar: gives an item")
	_reset(0)
	_player.hp = 2 * Balance.HULL_UNIT
	_resolve_forced(_event("back_alley_clinic"), 1, 1)
	_check(_player.hp == Balance.HULL_UNIT, "clinic: failed implant hurts but never kills")


## Every choice of every event resolves with plenty of money and hull.
func _test_every_choice_resolves() -> void:
	var pool: DecisionPool = load(POOL_PATH)
	var ok: bool = true
	for event: DecisionEventData in pool.events:
		for i: int in event.choices.size():
			_reset(500)
			var text: String = _director.call(&"resolve", event, i)
			if text == "":
				ok = false
				push_error("empty result: %s choice %d" % [event.id, i])
	_check(ok, "every choice of every event gives a result text")
	_check(not _player.is_dead, "no choice destroys the ship")


func _test_screen_flow() -> void:
	_reset(100)
	var screen: DecisionScreen = _run.get_node(^"DecisionScreen")
	_director.set(&"forced_event", _event("pirate_toll"))
	var done: Array[bool] = [false]
	var flow: Callable = func() -> void:
		await _director.call(&"run_before_floor", 2)
		done[0] = true
	flow.call()
	await process_frame
	_check(screen.visible and paused, "screen: shown and the game paused")
	var art: Node = screen.get_node(^"%Art")
	_check(art.get_child_count() == 1 and art.get_child(0).scene_file_path.ends_with("pirate_toll_illustration.tscn"), "screen: shows the event's illustration")
	screen.choose(0)
	await process_frame
	_check(_money() == 60, "screen: the choice is applied")
	_check(not done[0], "screen: waits for Continue after the result")
	screen.close()
	await process_frame
	_check(done[0] and not screen.visible and not paused, "screen: closes and unpauses")
	_check(art.get_child_count() == 0 or art.get_child(0).is_queued_for_deletion(), "screen: illustration removed on close")
	_director.set(&"forced_event", null)
	_director.set(&"chance", 0.0)
	_check(_director.call(&"choose_event", 5) == null, "director: chance 0 never shows an event")


func _test_condition_list_toggle() -> void:
	_reset(0)
	var list: ConditionList = _run.get_node(^"ConditionList")
	var box: VBoxContainer = list.get_node(^"%Box")
	ConditionList.show_details = false
	_director.call(&"resolve", _event("bounty_contract"), 0)
	await process_frame
	var line: Label = box.get_child(box.get_child_count() - 2) as Label
	_check(line != null and line.text == "Contrato del Gremio (1 piso)", "list: short by default")
	list.toggle_details()
	await process_frame
	line = box.get_child(box.get_child_count() - 2) as Label
	_check(line != null and line.text.contains("botín ×2,5 · 1 piso"), "list: Tab shows the details")
	list.toggle_details()


## Every event has its own illustration; it builds, animates and reacts
## without errors. An event without one gets the generic placeholder.
func _test_illustrations() -> void:
	var pool: DecisionPool = load(POOL_PATH) as DecisionPool
	var all_ok: bool = true
	var holder := Node2D.new()
	root.add_child(holder)
	for event: DecisionEventData in pool.events:
		var illustration := event.illustration.instantiate() as DecisionIllustration if event.illustration != null else null
		if illustration == null:
			all_ok = false
			push_error("no illustration for " + String(event.id))
			continue
		illustration.setup(event, Rect2(0, 0, 840, 900), Vector2(1600, 900))
		holder.add_child(illustration)
		illustration.react(0)
	_check(all_ok, "every event has a DecisionIllustration")
	for i: int in 3:
		await process_frame
	var animated: bool = true
	for child: Node in holder.get_children():
		animated = animated and (child as DecisionIllustration).time > 0.0
	_check(animated, "illustrations animate")
	holder.queue_free()
	var screen: DecisionScreen = _run.get_node(^"DecisionScreen")
	var plain := DecisionEventData.new()
	plain.choices = [DecisionChoice.new()]
	screen.open(plain, 0, 5)
	var art: Node = screen.get_node(^"%Art")
	_check(art.get_child(art.get_child_count() - 1).scene_file_path.ends_with("generic_illustration.tscn"), "event without illustration: generic placeholder")
	screen.close()
	await process_frame
