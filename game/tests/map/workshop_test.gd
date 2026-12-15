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
	_check(workshop.get_repair_amount(5) == 3, "repair: half the max hull, rounded up")

	var screen := WorkshopScreen.new()
	root.add_child(screen)
	await process_frame
	screen.open(workshop, null, hand)
	_check(screen.is_open and screen.get_upgradable() == [card], "the screen lists the upgradable cards")
	_check(screen.choose_upgrade(card), "upgrading from the screen")
	_check(not screen.is_open and Workshop.is_upgraded(hand.collection[1]), "the screen closes after one service")
	hand.queue_free()
	screen.queue_free()
	await _test_run_flow()
	print("Workshop: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_run_flow() -> void:
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	root.add_child(run)
	current_scene = run
	var screen: MapScreen = run.get_node("MapScreen")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var state: Node = root.get_node("GameState")
	var player: Player = run.get_node("Player")
	await _wait_for(func() -> bool: return screen.is_open, 3.0)

	# Workshop node: pauses, no wave, repairing ends the floor.
	player.hp = 1
	var node: MapNode = screen.get_view().available[0]
	node.type = MapNode.Type.WORKSHOP
	screen.choose(node)
	await _wait_for(func() -> bool: return run.get_node_or_null("WorkshopScreen") != null, 2.0)
	var workshop: WorkshopScreen = run.get_node_or_null("WorkshopScreen")
	_check(workshop != null and workshop.is_open and paused, "a workshop node opens the workshop (paused)")
	_check(not spawner.is_running, "the workshop has no wave")
	if workshop != null:
		workshop.choose_repair()
	_check(player.hp == 1 + (run.get(&"workshop") as Workshop).get_repair_amount(player.max_hp), "repair heals the hull")
	await _wait_for(func() -> bool: return screen.is_open, 3.0)
	_check(int(state.get(&"floor_number")) == 2 and screen.is_open, "after the workshop the map opens for floor 2")

	# Treasure node: one free item in the arena, picking it opens the next floor.
	var inventory: ItemInventory = run.get_node("ItemInventory")
	var items_before: int = inventory.get_owned_ids().size()
	node = screen.get_view().available[0]
	node.type = MapNode.Type.TREASURE
	screen.choose(node)
	var offer: ItemOffer = run.get_node("ItemOffer")
	await _wait_for(func() -> bool: return offer.is_open and not offer.get_pickups().is_empty(), 3.0)
	_check(offer.is_open and offer.get_pickups().size() == 1, "a treasure node lays one free item")
	_check(not spawner.is_running, "the treasure has no wave")
	if not offer.get_pickups().is_empty():
		# Fly out and back in: a pickup under the ship is not taken by itself.
		var spot: Vector2 = offer.get_pickups()[0].global_position
		player.global_position = spot + Vector2(0.0, 300.0) if player.global_position == spot else spot
	await _wait_for(func() -> bool: return screen.is_open, 5.0)
	_check(inventory.get_owned_ids().size() == items_before + 1, "the item is taken")
	_check(int(state.get(&"floor_number")) == 3 and screen.is_open, "after the treasure the map opens for floor 3")
	run.queue_free()
	await process_frame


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
