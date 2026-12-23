extends SceneTree
## Automatic checks for the quest chains on the run map: the abandoned ship
## decision starts "Nave abandonada", each step marks a portal of the next
## floor (type, text, revealed), the marked floor plays its changed wave,
## clearing the steps gives the Mapa estelar (star map unlocked), another
## portal loses the trail, and a step after a boss waits for the next stage.
## Run: godot --headless --path game -s res://tests/quests/quest_test.gd
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"
const QUEST_PATH: String = "res://data/quests/derelict_signal.tres"
const DECISION_PATH: String = "res://data/decisions/derelict_ship.tres"
const POOL_PATH: String = "res://data/decisions/decision_pool.tres"
const ITEM_POOL_PATH: String = "res://data/items/item_pool.tres"

var _failures: int = 0
var _floors: Array[WaveData] = []


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	_test_data()
	_test_step_wave()
	_test_pick_target()
	await _test_chain()
	await _test_live_wave()
	print("Quests: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _test_data() -> void:
	var quest: QuestData = load(QUEST_PATH)
	_check(quest != null and quest.steps.size() == 3, "quest: 3 steps")
	_check(quest.reward_item != null and quest.reward_item.id == &"star_map", "quest: reward is the star map")
	var star_map: ItemData = quest.reward_item
	_check(star_map.rarity == ItemData.Rarity.LEGENDARY, "star map is legendary (4)")
	_check(ItemIconDesigns.has_design(&"star_map"), "star map has its own icon")
	var item_pool: ItemPool = load(ITEM_POOL_PATH)
	var in_pool: bool = false
	for item: ItemData in item_pool.items:
		in_pool = in_pool or item.id == &"star_map"
	_check(in_pool, "star map is in the normal item pool")
	var decision: DecisionEventData = load(DECISION_PATH)
	var pool: DecisionPool = load(POOL_PATH)
	_check(pool.find(&"derelict_ship") != null, "abandoned ship is in the decision pool")
	var starts: int = 0
	for choice: DecisionChoice in decision.choices:
		for outcome: DecisionOutcome in choice.outcomes:
			if outcome.start_quest == quest:
				starts += 1
	_check(starts == 1, "one choice of the abandoned ship starts the quest")
	_check(not decision.can_appear_on(17), "the abandoned ship leaves room for its steps (max floor 16)")


func _test_step_wave() -> void:
	var quest: QuestData = load(QUEST_PATH)
	var wave: WaveData = load("res://data/waves/floor_03.tres")
	var spawns: int = wave.spawns.size()
	var radius: float = wave.spawn_radius_max
	var ambush: WaveData = quest.steps[0].apply_to(wave)
	_check(ambush != wave, "ambush step makes a copy of the wave")
	_check(ambush.spawn_radius_max == 300.0 and ambush.spawn_radius_min == 230.0, "ambush: enemies appear close around the ship")
	_check(ambush.spawns.size() == spawns + 1 and ambush.spawns.back().times == 3
			and ambush.spawns.back().interval == 0.0 and ambush.spawns.back().start_time == 0.0,
			"ambush: 3 extra squads at once when the wave starts")
	_check(wave.spawns.size() == spawns and wave.spawn_radius_max == radius, "the floor's .tres is untouched")
	_check(quest.steps[1].apply_to(wave) == wave, "a step without wave changes returns the same wave")


func _test_pick_target() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var shop := MapNode.new(MapNode.Type.SHOP)
	var combat := MapNode.new(MapNode.Type.COMBAT)
	var elite := MapNode.new(MapNode.Type.ELITE)
	var boss := MapNode.new(MapNode.Type.BOSS)
	_check(QuestDirector.pick_target([shop, combat, elite], MapNode.Type.ELITE, rng) == elite, "pick: a node of the step's type first")
	_check(QuestDirector.pick_target([shop, combat], MapNode.Type.ELITE, rng) == combat, "pick: else a fight, never the shop")
	_check(QuestDirector.pick_target([boss, shop], MapNode.Type.COMBAT, rng) == shop, "pick: anything before the boss")
	_check(QuestDirector.pick_target([boss], MapNode.Type.COMBAT, rng) == boss, "pick: the boss when it is the only way")


## Drives the director inside the real run scene, paused: the steps are
## played by emitting the map's signals.
func _test_chain() -> void:
	var run: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	(run.get_node("RunMap") as RunMap).map_seed = 42
	root.add_child(run)
	current_scene = run
	await process_frame
	await process_frame
	paused = true
	_floors.assign(run.get(&"floors"))
	var map: RunMap = run.get_node("RunMap")
	# Typed as Node: QuestDirector pulls in DecisionDirector (autoloads by name).
	var quests: Node = run.get_node("QuestDirector")
	var inventory: ItemInventory = run.get_node("ItemInventory")
	var quest: QuestData = load(QUEST_PATH)
	_check(map.wave_modifiers.size() >= 1, "the director registers its wave modifier")

	# The decision starts the quest (the run already is on its first floor).
	var first: MapNode = map.map.get_current()
	var director: Node = run.get_node("DecisionDirector")
	director.call(&"resolve", load(DECISION_PATH), 0)
	_check(quests.get(&"quest") == quest, "choosing to follow the instructions starts the quest")
	var target: MapNode = quests.get(&"target")
	_check(target != null and first.next.has(target), "step 1 marks one of the next portals")
	_check(target.type == MapNode.Type.COMBAT and target.quest_tag == &"derelict_signal"
			and target.quest_text != "" and map.is_revealed(target), "step 1 portal: a wave, with quest text, revealed")
	var wave: WaveData = RunMap.get_wave(_floors, target.floor_number)
	_check(map.modify_wave(target, wave).spawn_radius_max == 300.0, "the marked floor plays the ambush wave")
	for other: MapNode in first.next:
		if other != target:
			_check(map.modify_wave(other, wave) == wave, "other portals keep their wave")
			break
	_check(String(quests.call(&"describe")).begins_with("Nave abandonada 1/3"), "describe(): quest and step")

	# Steps 2 and 3, then the reward.
	var types: Array[MapNode.Type] = [MapNode.Type.ELITE, MapNode.Type.EVENT]
	for i: int in 2:
		map.visit(target)
		map.floor_finished.emit(target, true)
		var next: MapNode = quests.get(&"target")
		_check(next != null and target.next.has(next) and int(quests.get(&"step_index")) == i + 1,
				"step %d marks a portal after the last one" % (i + 2))
		_check(next.type == types[i] or next.type == MapNode.Type.BOSS,
				"step %d portal is a %s" % [i + 2, MapNode.type_name(types[i])])
		target = next
	var rewards: Array = []
	quests.connect(&"quest_completed", func(_q: QuestData, item: ItemData) -> void: rewards.append(item))
	map.visit(target)
	map.floor_finished.emit(target, true)
	_check(quests.get(&"quest") == null and (quests.get(&"completed_ids") as Array).has(&"derelict_signal"), "clearing step 3 completes the quest")
	_check(rewards.size() == 1 and rewards[0] != null and rewards[0].id == &"star_map", "the reward is the star map")
	_check(inventory.has_item(&"star_map"), "the star map is in the inventory")
	_check(map.star_map_unlocked, "the star map unlocks the whole map")
	_check(map.is_revealed(map.map.get_boss().previous[0]), "every node is revealed with the star map")

	# Another portal loses the trail.
	map.star_map_unlocked = false
	var failed: Array = []
	quests.connect(&"quest_failed", func(q: QuestData) -> void: failed.append(q))
	# Seed 42: the mandatory merchant comes right after step 3.
	_check(target.next.all(func(node: MapNode) -> bool: return node.mandatory), "the mandatory merchant is next")
	quests.call(&"start", quest)
	_check(quests.get(&"quest") == quest and quests.get(&"target") == null
			and target.next.all(func(node: MapNode) -> bool: return node.type == MapNode.Type.SHOP and node.quest_tag == &""),
			"a step never replaces the mandatory merchant: it waits")
	_pass_merchant(map, quests)
	var merchant: MapNode = map.map.get_current()
	var marked: MapNode = quests.get(&"target")
	_check(quests.get(&"quest") == quest and marked != null and merchant.next.has(marked),
			"passing the merchant keeps the trail and marks a portal after it")
	var detour: MapNode = null
	for node: MapNode in merchant.next:
		if node != marked:
			detour = node
	if detour == null:
		detour = map.map.get_boss()
	map.visit(detour)
	_check(failed.size() == 1 and quests.get(&"quest") == null, "flying through another portal fails the quest")
	_check(marked.quest_tag == &"" and marked.quest_text == "", "the lost portal is no longer marked")

	# Repeating the reward: the player already has the star map.
	quests.call(&"start", quest)
	_check(quests.get(&"quest") == quest, "a failed quest can start again (a new abandoned ship)")
	quests.call(&"abandon")

	# After a boss: the step waits for the next stage's first floor.
	var boss: MapNode = map.map.get_boss()
	map.visit(boss)
	quests.call(&"start", quest)
	_check(quests.get(&"quest") == quest and quests.get(&"target") == null, "after the boss the step waits for the next stage")
	var stage2: RunMapData = map.prepare(_floors, boss.floor_number + 1)
	var stage_start: MapNode = stage2.get_row(0)[1 % stage2.get_row(0).size()]
	map.visit(stage_start)
	_check(quests.get(&"quest") == quest, "the random first floor of a stage does not lose the trail")
	var waiting: MapNode = quests.get(&"target")
	_check(waiting != null and stage_start.next.has(waiting), "it marks one of the portals after it")
	_check(waiting.quest_tag == &"derelict_signal", "the new stage's portal carries the quest")

	# Duplicate reward: owned star map -> another legendary or money.
	for i: int in 3:
		_pass_merchant(map, quests)
		var step_target: MapNode = quests.get(&"target")
		map.visit(step_target)
		map.floor_finished.emit(step_target, true)
	_check(quests.get(&"quest") == null, "second chain completes")
	var second: ItemData = rewards.back() if rewards.size() == 2 else null
	_check(rewards.size() == 2 and (second == null or second.id != &"star_map"),
			"an owned star map is not given twice (%s)" % (second.id if second != null else "money"))
	run.queue_free()
	paused = false
	await process_frame
	await process_frame


## Plays the mandatory merchant if the current step waits behind it.
func _pass_merchant(map: RunMap, quests: Node) -> void:
	var current: MapNode = map.map.get_current()
	if quests.get(&"target") == null and not current.next.is_empty() and current.next[0].mandatory:
		map.visit(current.next[0])
		map.floor_finished.emit(current.next[0], true)


## The real flow: the quest starts on the first floor, the floor is cleared,
## the marked portal opens in the arena and the run plays it with the ambush.
func _test_live_wave() -> void:
	var run: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	(run.get_node("RunMap") as RunMap).map_seed = 7
	root.add_child(run)
	current_scene = run
	await process_frame
	await process_frame
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var route: RouteDirector = run.get_node("RouteDirector")
	var quests: Node = run.get_node("QuestDirector")
	quests.call(&"start", load(QUEST_PATH))
	var target: MapNode = quests.get(&"target")
	_check(target != null, "a quest started on floor 1 marks a portal of floor 2")
	await _finish_wave(run)
	var portal: RoutePortal = null
	for open: RoutePortal in route.portals:
		if open.node == target:
			portal = open
	_check(route.is_choosing and portal != null, "the marked place gets a portal")
	_check(portal != null and portal.revealed, "the marked portal is known (not \"?\")")
	route.choose(target)
	var waited: float = 0.0
	while not spawner.is_running and waited < 5.0:
		await create_timer(0.1).timeout
		waited += 0.1
	_check(spawner.is_running and spawner.current_wave.spawn_radius_max == 300.0,
			"the run plays the marked floor with the ambush wave")
	_check(quests.get(&"quest") != null, "flying to the marked portal keeps the quest")
	_check(spawner.alive_count >= 3, "the ambush squads are on screen (%d enemies)" % spawner.alive_count)
	run.queue_free()
	await process_frame


## Clears the wave: kills every enemy, takes the first card and flies into the
## first item offered, until the portals open.
func _finish_wave(run: Node) -> void:
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var reward: RewardScreen = run.get_node("RewardScreen")
	var offer: ItemOffer = run.get_node("ItemOffer")
	var player: Player = run.get_node("Player")
	var route: RouteDirector = run.get_node("RouteDirector")
	player.invulnerability_time = 999.0
	var deadline: float = Time.get_ticks_msec() + 60000.0
	Engine.time_scale = 10.0
	while Time.get_ticks_msec() < deadline:
		player.heal(999)
		if spawner.is_running:
			spawner.call(&"finish_wave")
		if reward.visible:
			reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
		if offer.is_open and not offer.get_choices().is_empty():
			offer.choose(0)
		if route.is_choosing and not route.portals.is_empty():
			break
		await process_frame
	Engine.time_scale = 1.0
