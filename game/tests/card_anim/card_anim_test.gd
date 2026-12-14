extends SceneTree
## Checks the animated card hand without a window: drawing, using, rejecting
## and jamming cards must not break, a used card flies to the discard tray as a
## ghost that frees itself, and timed card effects show a tag.
## Run: godot --headless --path game -s res://tests/card_anim/card_anim_test.gd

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
	var pile: CardDeckPile = sandbox.get_node(^"Hud/Margin/Layout/Bottom/Side/DeckPile")
	var effects: ActiveCardEffects = sandbox.get_node(^"%ActiveEffects")
	_check(view.get_view(0).card == hand.hand[0], "la vista muestra la carta del hueco 1")
	_check(pile.draw_count + pile.discard_count + 3 == hand.collection.size(),
			"el mazo y el descarte cuentan las cartas fuera de la mano")
	hand.add_energy(hand.max_energy)
	var cheapest: int = _cheapest_slot(hand)
	var played: CardData = hand.hand[cheapest]
	# Cards with several uses stay in the hand: play it until it leaves.
	var max_ghosts: int = 0
	var plays: int = 0
	for attempt: int in 40:
		if hand.hand[cheapest] != played:
			break
		hand.add_energy(hand.max_energy)
		if hand.play_slot(cheapest):
			plays += 1
			if plays == 1 and _has_timed_effect(played):
				_check(effects.get_tag_count() >= 1, "un efecto con duración muestra su etiqueta")
		for i: int in 10:
			max_ghosts = maxi(max_ghosts, _ghost_count(view))
			await create_timer(0.1).timeout
	_check(plays >= 1, "se juega la carta más barata")
	_check(max_ghosts >= 1, "la carta usada sale volando como copia")
	_check(pile.discard_count >= 1, "el descarte cuenta la carta usada")
	for i: int in 60:
		await process_frame
	_check(_ghost_count(view) == 0, "la copia se borra al llegar al descarte")
	hand.add_energy(-hand.max_energy)
	var rejected: Array[StringName] = []
	view.card_rejected.connect(func(_slot: int, reason: StringName) -> void: rejected.append(reason))
	hand.play_slot(_most_expensive_slot(hand))
	_check(rejected.has(&"no_energy") or hand.get_card_cost(hand.hand[_most_expensive_slot(hand)]) == 0,
			"sin energía la carta se rechaza y tiembla")
	hand.jam_slot(1, 0.2)
	await process_frame
	hand.start_floor()
	for i: int in 30:
		await process_frame
	_check(view.get_view(1).card == hand.hand[1], "un piso nuevo vuelve a llenar la mano")
	print("card_anim_test: %s" % ("OK" if _failures == 0 else "%d fallos" % _failures))
	quit(1 if _failures > 0 else 0)


func _cheapest_slot(hand: CardHand) -> int:
	var best: int = 0
	for slot: int in hand.hand.size():
		if hand.get_card_cost(hand.hand[slot]) < hand.get_card_cost(hand.hand[best]):
			best = slot
	return best


func _most_expensive_slot(hand: CardHand) -> int:
	var best: int = 0
	for slot: int in hand.hand.size():
		if hand.get_card_cost(hand.hand[slot]) > hand.get_card_cost(hand.hand[best]):
			best = slot
	return best


func _has_timed_effect(card: CardData) -> bool:
	for effect: CardEffect in card.effects:
		if effect is StatBuffEffect:
			return true
	return false


func _ghost_count(view: CardHandView) -> int:
	var count: int = 0
	for child: Node in view.get_children():
		if child is CardView and (child as CardView).top_level and not child.is_queued_for_deletion():
			count += 1
	return count


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FALLA: " + what)
