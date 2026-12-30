extends SceneTree
## Checks the workshop rules (repair, card upgrade), the workshop screen and
## the workshop and treasure nodes inside the real run (no wave, next floor).
## Run: godot --headless --path game -s res://tests/map/workshop_test.gd

var _failures: int = 0


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var workshop: Workshop = load("res://data/map/workshop.tres") as Workshop
	var card := CardData.new()
	card.display_name = "Prueba"
	card.uses = 2
	card.cooldown = 4.0
	_check(workshop.can_upgrade(card), "a plain card can be upgraded")
	var upgraded: CardData = workshop.make_upgrade(card)
	_check(upgraded.uses == 3 and is_equal_approx(upgraded.cooldown, 3.0), "upgrade: +1 use, cooldown x0.75")
	_check(upgraded.display_name == "Prueba+" and card.uses == 2, "the original card is untouched")
	_check(not workshop.can_upgrade(upgraded), "an upgraded card cannot be upgraded again")
	var hand := CardHand.new()
	hand.auto_start = false
	root.add_child(hand)
	hand.collection = [card, card]
	_check(workshop.get_upgradable(hand.collection).size() == 1, "repeated cards are listed once")
	var result: CardData = workshop.upgrade_in(hand, card)
	_check(result != null and hand.collection[0] == result and hand.collection[1] == card, "only one copy is swapped")
	_check(workshop.get_repair_amount(5 * Balance.HULL_UNIT) == 3 * Balance.HULL_UNIT, "repair: half the max hull, rounded up")

	var screen := WorkshopScreen.new()
	root.add_child(screen)
	await process_frame
	var state: Node = root.get_node("GameState")
	var shop: ShopConfig = load("res://data/shop/shop_config.tres") as ShopConfig
	var cheaper: bool = true
	for floor_number: int in range(1, 21):
		cheaper = cheaper and workshop.get_repair_price(floor_number) < shop.get_repair_price(0, floor_number) \
				and workshop.get_hull_raise_price(floor_number) < shop.get_hull_raise_price(0, floor_number)
	_check(cheaper, "repair and raise are cheaper than in the shop on every floor")
	state.call(&"add_loot", -int(state.get(&"money")), 0)
	screen.open(workshop, null, hand)
	_check(not screen.choose_upgrade(card) and screen.is_open and hand.collection[1] == card, "no money: refused, nothing changes")
	state.call(&"add_loot", 500, 0)
	var upgrade_price: int = screen.get_upgrade_price()
	_check(screen.is_open and screen.get_upgradable() == [card], "the screen lists the upgradable cards")
	workshop = workshop.duplicate() as Workshop
	workshop.services_per_visit = 1
	screen.open(workshop, null, hand)
	_check(screen.choose_upgrade(card), "upgrading from the screen")
	_check(int(state.get(&"money")) == 500 - upgrade_price, "the upgrade costs its price")
	_check(not screen.is_open and Workshop.is_upgraded(hand.collection[1]), "the screen closes after one service")
	var ship: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate()
	root.add_child(ship)
	ship.hp = ship.max_hp
	var max_hull: int = ship.max_hp
	screen.open(workshop, ship, hand)
	_check(screen.is_open and not screen.choose_repair(), "a full hull cannot be repaired, but can be raised")
	var before: int = int(state.get(&"money"))
	var raise_price: int = screen.get_hull_raise_price()
	_check(screen.choose_hull_raise(), "raising from the screen")
	_check(int(state.get(&"money")) == before - raise_price, "the raise costs its price")
	_check(ship.max_hp == max_hull + 3 * Balance.HULL_UNIT and ship.hp == max_hull + 3 * Balance.HULL_UNIT, "raise: +180 max hull, and it arrives full")
	_check(not screen.is_open, "the raise uses up the visit")
	state.call(&"add_loot", -int(state.get(&"money")), 0)
	screen.open(workshop, ship, hand)
	screen.leave()
	_check(not screen.is_open, "with no money the player can still leave")
	_test_stats(screen, ship, hand, state)
	ship.free()
	hand.queue_free()
	screen.queue_free()
	await _test_run_flow()
	print("Workshop: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## Stat services: what each one changes, two per visit, never the same twice.
func _test_stats(screen: WorkshopScreen, ship: Player, hand: CardHand, state: Node) -> void:
	var workshop: Workshop = load("res://data/map/workshop.tres") as Workshop
	state.call(&"add_loot", 2000, 0)
	var speed: float = ship.move_speed
	var rate: float = ship.attack_speed
	var damage: float = ship.damage
	var energy: float = hand.seconds_per_energy
	screen.open(workshop, ship, hand)
	var money: int = int(state.get(&"money"))
	var price: int = screen.get_stat_price(workshop.find_upgrade(&"engines"))
	_check(screen.choose_stat(&"engines") and is_equal_approx(ship.move_speed, speed * 1.12), "engines: +12 % speed")
	_check(int(state.get(&"money")) == money - price, "a stat service costs its price")
	_check(screen.is_open and not screen.choose_stat(&"engines"), "the same service is not paid twice in a visit")
	_check(screen.choose_stat(&"fire_rate") and is_equal_approx(ship.attack_speed, rate * 1.12), "fire rate: +12 %")
	_check(not screen.is_open, "the second service ends the visit")
	screen.open(workshop, ship, hand)
	_check(screen.choose_stat(&"caliber") and is_equal_approx(ship.damage, damage * 1.1), "caliber: +10 % damage")
	_check(screen.choose_stat(&"battery") and absf(energy / hand.seconds_per_energy - 1.15) < 0.001, "battery: energy 15 % faster")
	screen.open(workshop, ship, hand)
	_check(screen.choose_stat(&"shield") and ship.max_shield == Balance.HULL_UNIT, "shield: +60")
	_check(screen.choose_stat(&"engines"), "stat services repeat in another visit")
	screen.open(workshop, ship, hand)
	_check(not screen.choose_stat(&"shield") and ship.max_shield == Balance.HULL_UNIT, "the shield is sold once per run")
	state.call(&"add_loot", -int(state.get(&"money")), 0)
	_check(not screen.choose_stat(&"caliber"), "no money: a stat service is refused")
	screen.leave()


func _test_run_flow() -> void:
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	root.add_child(run)
	current_scene = run
	# Since #86 the route is picked by portals in the arena wall (RouteDirector),
	# not the map screen: the map screen only shows for the star map (M key).
	var director: RouteDirector = run.get_node("RouteDirector")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var state: Node = root.get_node("GameState")
	var player: Player = run.get_node("Player")
	(run.get_node("EventDirector") as EventDirector).event_chance = 0.0
	run.get_node("DecisionDirector").set(&"chance", 0.0)
	# Floor 1 is always a plain combat wave (stage start, no pick): clear it
	# fast and claim the reward so floor 2's portals open.
	await _play_floor_1(run, director)

	# Workshop node: pauses, no wave, repairing ends the floor.
	player.hp = 1
	state.call(&"add_loot", 500, 0)
	var node: MapNode = director.portals[0].node
	node.type = MapNode.Type.WORKSHOP
	director.choose(node)
	await _wait_for(func() -> bool: return run.get_node_or_null("WorkshopScreen") != null, 2.0)
	var workshop: WorkshopScreen = run.get_node_or_null("WorkshopScreen")
	_check(workshop != null and workshop.is_open and paused, "a workshop node opens the workshop (paused)")
	_check(not spawner.is_running, "the workshop has no wave")
	if workshop != null:
		workshop.choose_repair()
		_check(workshop.is_open, "one more service can be paid")
		workshop.leave()
	_check(player.hp == 1 + (run.get(&"workshop") as Workshop).get_repair_amount(player.max_hp), "repair heals the hull")
	await _wait_for(func() -> bool: return not director.portals.is_empty(), 3.0)
	_check(int(state.get(&"floor_number")) == 3 and not director.portals.is_empty(), "after the workshop the map opens for floor 3")

	# Treasure node: one free item in the arena, picking it opens the next floor.
	var inventory: ItemInventory = run.get_node("ItemInventory")
	var items_before: int = inventory.get_owned_ids().size()
	node = director.portals[0].node
	node.type = MapNode.Type.TREASURE
	director.choose(node)
	var offer: ItemOffer = run.get_node("ItemOffer")
	await _wait_for(func() -> bool: return offer.is_open and not offer.get_choices().is_empty(), 3.0)
	_check(offer.is_open and offer.get_choices().size() == 1, "a treasure node offers one free item")
	_check(not spawner.is_running, "the treasure has no wave")
	offer.choose(0)
	await _wait_for(func() -> bool: return not director.portals.is_empty(), 5.0)
	_check(inventory.get_owned_ids().size() == items_before + 1, "the item is taken")
	_check(int(state.get(&"floor_number")) == 4 and not director.portals.is_empty(), "after the treasure the map opens for floor 4")
	run.queue_free()
	await process_frame


## Floor 1 has no pick (stage start): a plain combat wave on its own timeline
## (squads trickle in over real in-game seconds). RunMap.auto_pick forces its
## type to COMBAT and skips the portal wait; 10x time scale (like
## run_smoke_test) gets through its timeline in far fewer frames. Switched
## back to normal before floor 2 so the portal picks behave like the real game.
func _play_floor_1(run: Node, director: RouteDirector) -> void:
	RunMap.auto_pick = true
	Engine.time_scale = 10.0
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var hand: CardHand = run.get_node("CardHand")
	var reward: RewardScreen = run.get_node("RewardScreen")
	var item_offer: ItemOffer = run.get_node("ItemOffer")
	var frames: int = 0
	while director.portals.is_empty() and frames < 1200:
		frames += 1
		await process_frame
		if spawner.is_running:
			for child: Node in spawner.get_children():
				var enemy: Enemy = child as Enemy
				if enemy != null and enemy.is_active:
					enemy.take_damage(999)
			hand.energy = hand.max_energy
			hand.draw_delay = 0.0
			for slot: int in hand.hand_size:
				if hand.play_slot(slot):
					break
		if reward.visible:
			RunMap.auto_pick = false
			reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
		if item_offer.is_open and not item_offer.get_choices().is_empty():
			item_offer.choose(0)
	Engine.time_scale = 1.0
	_check(frames < 1200 and not director.portals.is_empty(), "floor 1 resolves into floor 2's portals")


func _wait_for(condition: Callable, seconds: float) -> void:
	var deadline: float = Time.get_ticks_msec() + seconds * 1000.0
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
