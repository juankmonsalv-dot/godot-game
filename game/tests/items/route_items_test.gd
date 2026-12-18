extends SceneTree
## Automatic checks for the route and shop items (issue #74): Baliza afinada,
## Sonda, Diezmo, Ganzúa, Brújula de mercader, Ruta élite, Socio del
## mercader and the cursed Ojo del vacío and Ecos del abismo. Map rules run on many seeds with a RunMap of its own; shop,
## treasure and elite loot run inside the real run scene.
## Run: godot --headless --path game -s res://tests/items/route_items_test.gd
## Exits with code 1 if any check fails.

const RUN_SCENE: String = "res://levels/run/run.tscn"
const GENERATOR_PATH: String = "res://data/map/map_generator.tres"
const ITEMS_DIR: String = "res://data/items/"
const IDS: Array[String] = ["tuned_beacon", "probe", "tithe", "lockpick", "merchant_compass",
		"elite_route", "merchant_partner", "void_eye", "abyss_echoes"]
const SEEDS: int = 200

var _failures: int = 0
var _floors: Array[WaveData] = []


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	RunMap.auto_pick = true
	var run_scene: PackedScene = load(RUN_SCENE) as PackedScene
	var probe: Node = run_scene.instantiate()
	_floors.assign(probe.get(&"floors"))
	probe.free()
	_test_catalog()
	await _test_beacon_speed()
	_test_probe()
	_test_compass()
	_test_elite_route()
	_test_void_eye()
	_test_abyss_echoes()
	await _test_in_run()
	print("Route items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _item(id: String) -> ItemData:
	return load(ITEMS_DIR + id + ".tres") as ItemData


func _route_effect(id: String) -> RouteEffect:
	for effect: ItemEffect in _item(id).effects:
		if effect is RouteEffect:
			return effect
	return null


## A RunMap outside a run (no portals, no screen) with a fixed seed.
func _map(map_seed: int) -> RunMap:
	var map := RunMap.new()
	map.generator = load(GENERATOR_PATH) as MapGenerator
	map.rng.seed = map_seed
	return map


func _test_catalog() -> void:
	var pool: ItemPool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	var ids: Array[StringName] = []
	for item: ItemData in pool.items:
		ids.append(item.id)
	var missing: Array[String] = []
	for id: String in IDS:
		if not ids.has(StringName(id)) or _route_effect(id) == null:
			missing.append(id)
	_check(missing.is_empty(), "the pool has the 9 route items with a RouteEffect (missing %s)" % [missing])
	var tiers_ok: bool = true
	for id: String in ["tuned_beacon", "probe", "tithe", "lockpick"]:
		tiers_ok = tiers_ok and _item(id).rarity == ItemData.Rarity.FILLER
	for id: String in ["merchant_compass", "elite_route", "merchant_partner"]:
		tiers_ok = tiers_ok and _item(id).rarity == ItemData.Rarity.UPGRADE
	tiers_ok = tiers_ok and _item("void_eye").rarity == ItemData.Rarity.KEY \
			and _item("abyss_echoes").rarity == ItemData.Rarity.FILLER
	_check(tiers_ok, "five filler items, three upgrades and a key item")
	var cursed_ok: bool = _item("void_eye").is_cursed() and _item("abyss_echoes").is_cursed()
	for id: String in IDS.slice(0, 7):
		cursed_ok = cursed_ok and not _item(id).is_cursed()
	_check(cursed_ok, "only Ojo del vacío and Ecos del abismo are cursed (shown in red)")
	var icons: bool = true
	for id: String in IDS:
		icons = icons and ItemIconDesigns.has_design(StringName(id))
	_check(icons, "every route item has its own icon")


func _test_beacon_speed() -> void:
	var map: RunMap = _map(3)
	root.add_child(map)
	map.prepare(_floors, 1)
	_route_effect("tuned_beacon").apply_to_map(map)
	_check(is_equal_approx(map.beacon_speed, 1.3), "Baliza afinada: beacons 30 %% faster (%.2f)" % map.beacon_speed)
	var route := RouteDirector.new()
	route.run_map = map
	route.capture_time = 3.0
	root.add_child(route)
	map.visit(map.map.get_row(0)[0])
	route.start_beacons(map.get_next_nodes())
	route._spawn_beacons(route._beacon_timer)
	var expected: float = 3.0 / 1.3
	_check(not route.beacons.is_empty() and is_equal_approx(route.beacons[0].capture_time, expected),
			"a beacon takes %.2f s instead of 3" % expected)
	route.clear()
	route.queue_free()
	map.queue_free()
	await process_frame


func _test_probe() -> void:
	var revealed_ok: int = 0
	var tried: int = 0
	var plain_hidden: int = 0
	for s: int in SEEDS:
		var map: RunMap = _map(s + 1)
		map.stage_reveals = 1
		map.prepare(_floors, 1)
		var start: MapNode = map.map.get_row(0)[0]
		map.visit(start)
		var known: int = 0
		for node: MapNode in start.next:
			if node.revealed:
				known += 1
		tried += 1
		if known == 1:
			revealed_ok += 1
		# Without the probe nothing is known at the start of a stage.
		var plain: RunMap = _map(s + 1)
		plain.prepare(_floors, 1)
		var plain_start: MapNode = plain.map.get_row(0)[0]
		plain.visit(plain_start)
		for node: MapNode in plain_start.next:
			if node.revealed:
				plain_hidden += 1
		map.free()
		plain.free()
	_check(revealed_ok == tried, "Sonda: one first portal of the stage is known (%d of %d maps)" % [revealed_ok, tried])
	_check(plain_hidden == 0, "without the Sonda no first portal is known")
	# Later rows of the stage are not revealed by the probe.
	var later: RunMap = _map(11)
	later.stage_reveals = 1
	later.prepare(_floors, 1)
	later.visit(later.map.get_row(0)[0])
	var second: MapNode = later.map.get_current().next[0]
	later.visit(second)
	var later_known: int = 0
	for node: MapNode in second.next:
		if node.revealed:
			later_known += 1
	_check(later_known == 0, "Sonda only acts at the start of the stage")
	later.free()


func _test_compass() -> void:
	var steps: int = 0
	var with_service: int = 0
	var shown: int = 0
	for s: int in SEEDS:
		var map: RunMap = _map(s + 1)
		map.guarantee_service = true
		map.prepare(_floors, 1)
		var node: MapNode = map.map.get_row(0)[map.rng.randi_range(0, map.map.get_row(0).size() - 1)]
		while node != null:
			map.visit(node)
			var options: Array[MapNode] = node.next
			if options.is_empty() or options[0].type == MapNode.Type.BOSS:
				break
			steps += 1
			var service: MapNode = null
			for option: MapNode in options:
				if option.type == MapNode.Type.SHOP or option.type == MapNode.Type.WORKSHOP:
					service = option
			if service != null:
				with_service += 1
				if service.revealed:
					shown += 1
			node = options[map.rng.randi_range(0, options.size() - 1)]
		map.free()
	_check(steps > 0 and with_service == steps,
			"Brújula de mercader: a shop or workshop portal every time (%d of %d)" % [with_service, steps])
	_check(shown == with_service, "the compass shows which portal it is (%d of %d)" % [shown, with_service])


func _test_elite_route() -> void:
	var more: int = 0
	var total_plain: int = 0
	var total_extra: int = 0
	for s: int in SEEDS:
		var plain: RunMap = _map(s + 1)
		var plain_count: int = plain.prepare(_floors, 1).count_type(MapNode.Type.ELITE)
		var extra: RunMap = _map(s + 1)
		extra.extra_elites = 1
		var extra_count: int = extra.prepare(_floors, 1).count_type(MapNode.Type.ELITE)
		total_plain += plain_count
		total_extra += extra_count
		if extra_count == plain_count + 1:
			more += 1
		plain.free()
		extra.free()
	_check(more >= SEEDS * 9 / 10, "Ruta élite: one more elite per stage map (%d of %d maps; %d → %d elites)"
			% [more, SEEDS, total_plain, total_extra])
	# Picked mid-stage: elites go past the portals the ship can already reach.
	var map: RunMap = _map(21)
	map.prepare(_floors, 1)
	map.visit(map.map.get_row(0)[0])
	var reachable: Array[MapNode] = map.get_next_nodes()
	var types_before: Array[MapNode.Type] = []
	for node: MapNode in reachable:
		types_before.append(node.type)
	var before: int = map.map.count_type(MapNode.Type.ELITE)
	var added: int = map.add_elites(1)
	var untouched: bool = true
	for i: int in reachable.size():
		untouched = untouched and reachable[i].type == types_before[i]
	_check(added == 1 and map.map.count_type(MapNode.Type.ELITE) == before + 1 and untouched,
			"an elite is added to the rest of the current stage, not to the next portals")
	map.free()


func _test_void_eye() -> void:
	var map: RunMap = _map(31)
	_route_effect("void_eye").apply_to_map(map)
	map.prepare(_floors, 1)
	_check(map.star_map_unlocked and map.void_eye, "Ojo del vacío: the whole map is visible")
	map.visit(map.map.get_row(0)[0])
	var next: Array[MapNode] = map.get_next_nodes()
	var beacons: int = 0
	for node: MapNode in next:
		if map.needs_beacon(node):
			beacons += 1
	_check(next.size() > 0 and beacons == next.size(), "signals still appear for every next place (%d)" % beacons)
	next[0].revealed = true
	var decoded_type: MapNode.Type = next[0].type
	var changed: int = map.apply_void_eye(next)
	var elites_ok: bool = next[0].type == decoded_type
	for i: int in range(1, next.size()):
		elites_ok = elites_ok and (next[i].type == MapNode.Type.ELITE or next[i].type == MapNode.Type.BOSS)
	_check(elites_ok and changed <= next.size() - 1,
			"undecoded portals lead to elites, decoded ones keep their place (%d changed)" % changed)
	map.free()


func _test_abyss_echoes() -> void:
	var more: int = 0
	for s: int in SEEDS:
		var plain: RunMap = _map(s + 1)
		var plain_count: int = plain.prepare(_floors, 1).count_type(MapNode.Type.DECISION)
		var extra: RunMap = _map(s + 1)
		_route_effect("abyss_echoes").apply_to_map(extra)
		var data: RunMapData = extra.prepare(_floors, 1)
		var echoes: int = 0
		for node: MapNode in data.get_all_nodes():
			if node.echo and node.type == MapNode.Type.DECISION:
				echoes += 1
		if data.count_type(MapNode.Type.DECISION) == plain_count + 1 and echoes == 1:
			more += 1
		plain.free()
		extra.free()
	_check(more >= SEEDS * 9 / 10, "Ecos del abismo: one more decision per stage, marked as an echo (%d of %d)"
			% [more, SEEDS])
	var pool: DecisionPool = load("res://data/decisions/decision_pool.tres") as DecisionPool
	var rng := RandomNumberGenerator.new()
	var all_cursed: bool = true
	for i: int in 50:
		rng.seed = i + 1
		all_cursed = all_cursed and DecisionPool.has_curse_option(pool.pick(5, rng, [], true))
	_check(all_cursed, "an echo decision always has a choice with a curse")


func _test_in_run() -> void:
	var run: Node = (load(RUN_SCENE) as PackedScene).instantiate()
	root.add_child(run)
	current_scene = run
	await process_frame
	await process_frame
	var inventory: ItemInventory = run.get_node("ItemInventory")
	var shop: Shop = run.get_node("Shop")
	var map: RunMap = run.get_node("RunMap")
	var offer: ItemOffer = run.get_node("ItemOffer")
	var state: Node = root.get_node("GameState")

	# Items reach the run's map through the group.
	inventory.add_item(_item("tuned_beacon"))
	inventory.add_item(_item("probe"))
	inventory.add_item(_item("merchant_compass"))
	_check(is_equal_approx(map.beacon_speed, 1.3) and map.stage_reveals == 1 and map.guarantee_service,
			"route items change the run's map when picked up")

	# Diezmo: more money, dearer shop.
	shop.rng.seed = 5
	shop.stock(3, 1)
	var item_price: int = shop.get_item_price(0)
	var card_price: int = shop.get_card_price(0)
	var repair_price: int = shop.get_repair_price()
	inventory.add_item(_item("tithe"))
	_check(is_equal_approx(inventory.money_multiplier, 1.2), "Diezmo: +20 %% money (×%.2f)" % inventory.money_multiplier)
	_check(shop.get_item_price(0) == roundi(item_price * 1.1) and shop.get_card_price(0) == roundi(card_price * 1.1)
			and shop.get_repair_price() == roundi(repair_price * 1.1),
			"Diezmo: the shop charges 10 %% more (%d → %d)" % [item_price, shop.get_item_price(0)])

	# Socio del mercader: one free item per stage.
	shop.stock(3, 1)
	_check(shop.free_item_index == -1, "no free item without the Socio")
	inventory.add_item(_item("merchant_partner"))
	shop.stock(3, 1)
	var free: int = shop.free_item_index
	_check(free >= 0 and shop.get_item_price(free) == 0 and shop.item_block_reason(free) == "",
			"Socio del mercader: one item costs 0 $ and can be bought broke")
	state.call(&"reset")
	_check(shop.buy_item(free) and int(state.get(&"money")) == 0, "the free item is bought for nothing")
	shop.stock(4, 1)
	_check(shop.free_item_index == -1, "only once per stage")
	shop.stock(9, 2)
	_check(shop.free_item_index >= 0, "the next stage has a free item again")
	shop.stock(10, 2)
	_check(shop.free_item_index >= 0, "an unbought free item waits for the next shop of the stage")

	# Ganzúa: treasures offer two items.
	offer.clear()
	await process_frame
	inventory.add_item(_item("lockpick"))
	run.call(&"_open_treasure")
	await process_frame
	_check(offer.get_choices().size() == 2, "Ganzúa: the treasure offers 2 items (%d)" % offer.get_choices().size())
	offer.clear()

	# ADN titánico: 3 items after a wave instead of 2.
	run.call(&"_offer_items")
	await process_frame
	_check(offer.get_choices().size() == 2, "without ADN titánico a wave offers 2 items (%d)" % offer.get_choices().size())
	offer.clear()
	inventory.add_item(_item("titan_dna"))
	run.call(&"_offer_items")
	await process_frame
	_check(offer.get_choices().size() == 3, "ADN titánico: a wave offers 3 items (%d)" % offer.get_choices().size())
	offer.clear()

	# Ruta élite: elites give one more item to choose from.
	inventory.add_item(_item("elite_route"))
	_check(map.extra_elites == 1 and inventory.elite_bonus_items == 1, "Ruta élite reaches the map and the loot")
	var base_bonus: int = (run.get(&"elite_reward") as EventReward).bonus_items
	run.set(&"_node", MapNode.new(MapNode.Type.ELITE))
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	spawner.stop_wave()
	run.call(&"_on_wave_cleared", null)
	var reward: EventReward = run.get(&"_event_reward")
	_check(reward != null and reward.bonus_items == base_bonus + 1,
			"an elite pays %d bonus item(s) instead of %d" % [base_bonus + 1, base_bonus])
	paused = false

	# Ecos del abismo: visiting an echo decision asks the director for a cursed event.
	var director: DecisionDirector = run.get_node("DecisionDirector")
	var echo := MapNode.new(MapNode.Type.DECISION, 1, 0)
	echo.echo = true
	map.visit(echo)
	var event: DecisionEventData = director.choose_event(5, true)
	_check(DecisionPool.has_curse_option(event), "the run's director picks a cursed decision for an echo place")
	run.queue_free()
	await process_frame
