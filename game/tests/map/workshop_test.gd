extends SceneTree
## Checks the workshop rules (repair, card upgrade) and the workshop screen.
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
	print("Workshop: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
