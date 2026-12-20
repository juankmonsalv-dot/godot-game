extends SceneTree
## The "RECARGANDO" veil must disappear when a card's cooldown ends.
## Run: godot --headless --path game -s res://tests/cards/card_cooldown_ui_test.gd

const SANDBOX: String = "res://tests/card_anim_sandbox/card_anim_sandbox.tscn"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sandbox: Node = (load(SANDBOX) as PackedScene).instantiate()
	root.add_child(sandbox)
	await process_frame
	var hand: CardHand = sandbox.get_node(^"CardHand")
	var view: CardHandView = sandbox.get_node(^"%Hand")
	hand.draw_delay = 0.0
	for cooldown: float in [0.3, 0.5, 1.0]:
		var card := CardData.new()
		card.id = &"probe"
		card.display_name = "probe"
		card.cost = 0
		card.uses = 3
		card.cooldown = cooldown
		hand.set_slot_card(0, card)
		await process_frame
		_check(hand.play_slot(0), "plays (cooldown %s)" % cooldown)
		await create_timer(cooldown + 0.4).timeout
		await process_frame
		var cardview: CardView = view.get_view(0)
		_check(hand.get_slot_state(0) != CardHand.SlotState.COOLDOWN, "hand ready (cooldown %s)" % cooldown)
		_check(cardview._fx.cooldown == 0.0, "veil gone (cooldown %s): %s" % [cooldown, cardview._fx.cooldown])
		_check(cardview.modulate.a == 1.0, "card not dimmed (cooldown %s)" % cooldown)
	# Between floors (end_floor) the hand does not process: a card played then
	# must still finish its cooldown.
	hand.end_floor()
	var card2 := CardData.new()
	card2.id = &"probe2"
	card2.display_name = "probe2"
	card2.cost = 0
	card2.uses = 3
	card2.cooldown = 0.4
	hand.set_slot_card(0, card2)
	await process_frame
	_check(hand.play_slot(0), "plays between floors")
	await create_timer(1.0).timeout
	_check(hand.get_slot_state(0) != CardHand.SlotState.COOLDOWN, "ready after cooldown between floors")
	_check(view.get_view(0)._fx.cooldown == 0.0, "veil gone between floors")
	# Steady 60 FPS (vsync): a float32 cooldown leaves a tiny remainder on the
	# last frame (~1e-6 s). The veil ratio then went 1e-6 -> 0, which
	# is_equal_approx swallowed, so the veil stayed drawn forever (#98 again).
	for cooldown: float in [1.0, 3.0, 6.0]:
		var card3 := CardData.new()
		card3.id = &"probe3"
		card3.display_name = "probe3"
		card3.cost = 0
		card3.uses = 3
		card3.cooldown = cooldown
		hand.set_slot_card(0, card3)
		await process_frame
		hand.set_process(false)
		view.set_process(false)
		_check(hand.play_slot(0), "plays at fixed 60 FPS (cooldown %s)" % cooldown)
		var frames: int = 0
		while hand.get_slot_cooldown(0) > 0.0 and frames < 2000:
			hand._process(1.0 / 60.0)
			view._process(1.0 / 60.0)
			frames += 1
		view._process(1.0 / 60.0)
		hand.set_process(true)
		_check(view.get_view(0)._fx.cooldown == 0.0,
				"veil gone at fixed 60 FPS (cooldown %s): %s" % [cooldown, view.get_view(0)._fx.cooldown])
	print("card_cooldown_ui_test: %s" % ("OK" if _failures == 0 else "%d fallos" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
