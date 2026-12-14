extends SceneTree
## Automatic checks for card depth: costs, several uses, cooldown, draw delay,
## slot states and the signals the hand UI animates from.
## Time is advanced by calling CardHand._process() by hand, so it is exact.
## Run: godot --headless --path game -s res://tests/cards/card_depth_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const CARD_DIR: String = "res://data/cards/"

var _failures: int = 0
var _world: Node2D
var _player: Player
## Every signal the hand sent, in order: [name, args...].
var _log: Array[Array] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	_test_effect_duration()
	_test_multi_use_and_cooldown()
	_test_last_use_discards_and_draws()
	_test_slot_states()
	_test_active_effects()
	_test_end_floor_resets()
	_test_set_slot_card()
	print("Card depth: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _card(id: StringName, cost: int, uses: int, cooldown: float, duration: float = 3.0) -> CardData:
	var card := CardData.new()
	card.id = id
	card.display_name = String(id)
	card.cost = cost
	card.uses = uses
	card.cooldown = cooldown
	var buff := StatBuffEffect.new()
	buff.stat = &"move_speed"
	buff.percent = 0.1
	buff.duration = duration
	card.effects = [buff]
	return card


## A started hand whose collection is `cards` (dealt in a known order: the
## deck pops from the back, so with no shuffle seed we sort by putting the
## same card everywhere when order matters).
func _hand(cards: Array[CardData]) -> CardHand:
	if _world != null:
		_world.queue_free()
	_world = Node2D.new()
	root.add_child(_world)
	_player = PLAYER_SCENE.instantiate()
	_world.add_child(_player)
	var hand := CardHand.new()
	hand.auto_start = false
	hand.rng_seed = 7
	hand.collection = cards
	hand.starting_energy = 3.0
	hand.seconds_per_energy = 0.0  # no regen: energy only moves when a card is paid
	_world.add_child(hand)
	_log.clear()
	for signal_name: StringName in [&"card_drawn", &"card_used", &"card_played", &"card_discarded",
			&"slot_cooldown_started", &"slot_ready", &"slot_state_changed", &"card_effect_started",
			&"card_effect_ended", &"card_rejected"]:
		hand.connect(signal_name, _record.bind(signal_name))
	hand.start_floor()
	return hand


## Signals send their own args first, then the bound name.
func _record(a: Variant = null, b: Variant = null, c: Variant = null, d: Variant = null) -> void:
	var args: Array = [a, b, c, d].filter(func(v: Variant) -> bool: return v != null)
	var signal_name: StringName = args.pop_back()
	var entry: Array = [signal_name]
	entry.append_array(args)
	_log.append(entry)


func _names() -> Array[StringName]:
	var names: Array[StringName] = []
	for entry: Array in _log:
		names.append(entry[0])
	return names


func _test_catalog() -> void:
	var costs: Dictionary = {}
	var multi_use: int = 0
	for file: String in DirAccess.get_files_at(CARD_DIR):
		var card: CardData = load(CARD_DIR + file.trim_suffix(".remap")) as CardData
		if card == null:
			continue
		costs[card.cost] = true
		if card.uses > 1:
			multi_use += 1
			_check(card.cooldown > 0.0, "%s: several uses come with a cooldown" % card.id)
	_check(costs.size() == 4, "card costs cover 0, 1, 2 and 3 (%s)" % [costs.keys()])
	_check(multi_use >= 4, "at least 4 multi-use cards (%d)" % multi_use)
	var belt: CardData = load(CARD_DIR + "ammo_belt.tres")
	_check(belt.get_reuse_text() == "3 usos · recarga 3 s", "reuse text: '%s'" % belt.get_reuse_text())


func _test_effect_duration() -> void:
	_check(is_equal_approx(_card(&"t", 1, 1, 0.0, 4.0).get_effect_duration(), 4.0), "timed card lasts its buff")
	_check(_card(&"f", 1, 1, 0.0, 0.0).get_effect_duration() == CardData.DURATION_REST_OF_FLOOR,
			"duration 0 buff = rest of floor (-1)")
	var heal := CardData.new()
	heal.effects = [HealEffect.new()]
	_check(heal.get_effect_duration() == 0.0, "heal is instant (0)")


func _test_multi_use_and_cooldown() -> void:
	var card: CardData = _card(&"triple", 1, 3, 2.0)
	var hand: CardHand = _hand([card, card, card])
	_check(hand.get_uses_left(0) == 3, "a fresh card has all its uses")
	_check(hand.play_slot(0), "first use plays")
	_check(hand.hand[0] == card and hand.get_uses_left(0) == 2, "the card stays in the hand with 2 uses")
	var names: Array[StringName] = _names()
	_check(names.find(&"card_used") >= 0 and names.find(&"card_used") < names.find(&"card_played"),
			"card_used is sent before card_played")
	_check(names.has(&"slot_cooldown_started") and not names.has(&"card_discarded"), "cooldown starts, no discard")
	_check(hand.get_slot_state(0) == CardHand.SlotState.COOLDOWN, "slot state = COOLDOWN")
	_check(is_equal_approx(hand.get_slot_cooldown(0), 2.0) and is_equal_approx(hand.get_slot_cooldown_ratio(0), 1.0),
			"cooldown 2 s, ratio 1")
	_check(not hand.play_slot(0) and _log[-1] == [&"card_rejected", 0, &"cooldown"], "rejected while cooling down")
	_check(is_equal_approx(hand.energy, 2.0), "a rejected play costs nothing")
	hand._process(1.0)
	_check(is_equal_approx(hand.get_slot_cooldown_ratio(0), 0.5), "half way: ratio 0.5")
	_log.clear()
	hand._process(1.01)
	_check(_names().has(&"slot_ready") and hand.get_slot_state(0) == CardHand.SlotState.READY, "slot_ready and READY after 2 s")
	_check(hand.play_slot(0) and hand.get_uses_left(0) == 1, "second use")


func _test_last_use_discards_and_draws() -> void:
	var single: CardData = _card(&"single", 0, 1, 0.0)
	var hand: CardHand = _hand([single, single, single, single])
	_log.clear()
	_check(hand.play_slot(1), "one-use card plays")
	var names: Array[StringName] = _names()
	_check(names.find(&"card_played") < names.find(&"card_discarded") and not names.has(&"card_used"),
			"last use: card_played then card_discarded, no card_used")
	_check(hand.hand[1] == null and hand.get_slot_state(1) == CardHand.SlotState.DRAWING, "slot waits to draw")
	_check(not hand.play_slot(1) and _log[-1] == [&"card_rejected", 1, &"drawing"], "rejected while drawing")
	_log.clear()
	hand._process(hand.draw_delay + 0.01)
	_check(_names().has(&"card_drawn") and hand.hand[1] != null, "a new card is drawn after draw_delay")
	_check(hand.get_slot_state(1) == CardHand.SlotState.READY, "and is READY")
	hand.draw_delay = 0.0
	_log.clear()
	hand.play_slot(1)
	names = _names()
	_check(names.find(&"card_discarded") < names.find(&"card_drawn"), "draw_delay 0: discard then draw at once")


func _test_slot_states() -> void:
	var pricey: CardData = _card(&"pricey", 3, 1, 0.0)
	var cheap: CardData = _card(&"cheap", 0, 1, 0.0)
	var hand: CardHand = _hand([pricey, pricey, pricey, cheap])
	hand.draw_delay = 0.0
	var slot: int = hand.hand.find(pricey)
	_check(hand.get_slot_state(slot) == CardHand.SlotState.READY, "3 energy: a 3-cost card is READY")
	hand.add_energy(-1.0)
	_check(hand.get_slot_state(slot) == CardHand.SlotState.NO_ENERGY, "2 energy: NO_ENERGY")
	_log.clear()
	hand.add_energy(-0.5)
	_check(not _names().has(&"slot_state_changed"), "no signal when the state does not change")
	hand.jam_slot(slot, 1.0)
	_check(hand.get_slot_state(slot) == CardHand.SlotState.JAMMED, "jammed wins over everything")
	hand._process(1.01)
	_check(hand.get_slot_state(slot) == CardHand.SlotState.NO_ENERGY, "after the jam: NO_ENERGY again")


func _test_active_effects() -> void:
	var timed: CardData = _card(&"timed", 0, 1, 0.0, 2.0)
	var hand: CardHand = _hand([timed, timed, timed, timed])
	hand.play_slot(0)
	var started: Array = _log.filter(func(e: Array) -> bool: return e[0] == &"card_effect_started")
	_check(started.size() == 1 and started[0][1] == timed and is_equal_approx(started[0][3], 2.0),
			"card_effect_started(card, play_id, 2 s)")
	_check(hand.get_active_effects().size() == 1, "one active effect")
	_log.clear()
	hand._process(2.01)
	_check(_names().has(&"card_effect_ended") and hand.get_active_effects().is_empty(), "it ends after 2 s")
	var heal := CardData.new()
	heal.effects = [HealEffect.new()]
	heal.cost = 0
	hand.set_slot_card(0, heal)
	_log.clear()
	hand.play_slot(0)
	_check(not _names().has(&"card_effect_started"), "instant cards do not start an effect")


func _test_end_floor_resets() -> void:
	var card: CardData = _card(&"floor", 0, 2, 5.0, 0.0)
	var hand: CardHand = _hand([card, card, card])
	hand.play_slot(0)
	_check(hand.get_active_effects()[0].duration == CardData.DURATION_REST_OF_FLOOR, "rest-of-floor effect is active")
	_log.clear()
	hand.end_floor()
	var names: Array[StringName] = _names()
	_check(names.has(&"card_effect_ended") and names.has(&"slot_ready"), "end_floor ends effects and cooldowns")
	hand.start_floor()
	_check(hand.get_uses_left(0) == 2 and hand.get_slot_state(0) == CardHand.SlotState.READY,
			"next floor: fresh hand with full uses")


func _test_set_slot_card() -> void:
	var a: CardData = _card(&"a", 0, 1, 0.0)
	var b: CardData = _card(&"b", 0, 3, 1.0)
	var hand: CardHand = _hand([a, a, a, a])
	var discard_before: int = hand.deck.discard_pile.size()
	hand.set_slot_card(0, b)
	_check(hand.hand[0] == b and hand.get_uses_left(0) == 3, "set_slot_card puts the card with all its uses")
	_check(hand.deck.discard_pile.size() == discard_before + 1, "the old card goes to the discard pile")
