class_name CardHand
extends Node
## The cards the player can play during a floor: a hand of 3 slots (Q, E, R),
## energy that refills over time, and the deck behind them.
## A card can have several uses (CardData.uses) with a cooldown between them
## (CardData.cooldown); after the last use it goes to the discard pile and the
## slot draws a new card after draw_delay.
## Add it to the floor scene; it finds the ship through the "player" group.
## The UI animates from the signals below and reads progress with the get_* queries.

signal hand_changed(hand: Array[CardData])
signal energy_changed(energy: float, max_energy: float)
signal card_played(card: CardData, slot: int)
## reason: &"empty_slot", &"no_energy", &"no_target", &"jammed", &"cooldown", &"drawing"
signal card_rejected(slot: int, reason: StringName)
## A slot was jammed (solar storm) or works again. Jammed slots cannot be played.
signal slot_jammed_changed(slot: int, jammed: bool)
## A card entered a slot (start of floor or refill after a discard).
signal card_drawn(card: CardData, slot: int)
## The card was played and STAYS in the hand (uses left > 0). Sent before card_played.
signal card_used(card: CardData, slot: int, uses_left: int)
## The card was paid with hull instead of energy. Sent before card_used and card_played.
signal card_paid_with_hull(card: CardData, slot: int)
## The card used its last use and left the hand for the discard pile (or, with
## CardData.once_per_floor, for the rest of the floor).
## Sent after card_played and before the card_drawn of its replacement.
signal card_discarded(card: CardData, slot: int)
## The slot must wait `seconds` before its card can be played again.
signal slot_cooldown_started(slot: int, seconds: float)
## The cooldown of the slot ended.
signal slot_ready(slot: int)
## Sent only when the state of a slot changes (see SlotState).
signal slot_state_changed(slot: int, state: SlotState)
## A played card's effect is running. duration: seconds, or
## CardData.DURATION_REST_OF_FLOOR (-1). Instant cards do not send it.
signal card_effect_started(card: CardData, play_id: int, duration: float)
## That effect ran out (or the floor ended).
signal card_effect_ended(card: CardData, play_id: int)
signal deck_counts_changed(draw_count: int, discard_count: int)

## What a slot can do right now. Priority when several apply:
## JAMMED > DRAWING > EMPTY > COOLDOWN > NO_ENERGY > READY.
enum SlotState { EMPTY, DRAWING, READY, NO_ENERGY, COOLDOWN, JAMMED }

const SLOT_ACTIONS: Array[StringName] = [&"card_1", &"card_2", &"card_3"]

@export var starter_deck: CardPool
@export var hand_size: int = 3
@export var max_energy: float = 3.0
## Seconds to refill 1 energy point.
@export var seconds_per_energy: float = 3.0
@export var starting_energy: float = 1.0
## Seconds an emptied slot waits before drawing its next card (time for the
## discard/draw animation). 0 = draw at once.
@export var draw_delay: float = 0.35
## Items: every card costs this much less (never below 0).
@export var cost_discount: int = 0
## Items: hull paid to play a card when the energy is not enough (0 = off). Pacto de sangre.
@export var hull_payment: int = 0
## Items: extra times the effects of a card paid with hull are applied.
@export var hull_payment_extra_plays: int = 0
## Items: each floor starts with full energy instead of starting_energy.
@export var start_with_full_energy: bool = false
## Fixed seed for repeatable runs. 0 = random.
@export var rng_seed: int = 0
## Draw the first hand on _ready. The run turns it off and calls start_floor() itself.
@export var auto_start: bool = true

## The run's card list. Grows with rewards; survives end_floor().
var collection: Array[CardData] = []
var hand: Array[CardData] = []
var energy: float = 0.0
## Extra energy for the next floor only (Célula sobrecargada adds it on clear).
var bonus_energy_next_floor: float = 0.0
var deck: Deck
## Cards that can still be played without paying energy (Perforadora). Cards
## that already cost nothing do not use them up.
var free_plays: int = 0:
	set(value):
		free_plays = maxi(0, value)
		hand_changed.emit(hand)
		_refresh_states()

var _rng := RandomNumberGenerator.new()
var _buffs: StatBuffs
var _target: Node
## Seconds left jammed, per slot (0 = works).
var _jammed_left: PackedFloat32Array = PackedFloat32Array()
var _uses_left: PackedInt32Array = PackedInt32Array()
## False between floors: the hand keeps ticking (cooldowns, draws) but energy does not regenerate.
var _regen_active: bool = false
var _cooldown_left: PackedFloat32Array = PackedFloat32Array()
var _cooldown_total: PackedFloat32Array = PackedFloat32Array()
## Seconds until the slot draws (0 = not waiting to draw).
var _draw_left: PackedFloat32Array = PackedFloat32Array()
var _slot_states: PackedInt32Array = PackedInt32Array()
## Running card effects: {card, play_id, duration, time_left}. time_left < 0 = rest of floor.
var _active_effects: Array[Dictionary] = []
var _next_play_id: int = 1


func _ready() -> void:
	add_to_group(&"card_hand")
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_buffs = StatBuffs.new()
	_buffs.name = "StatBuffs"
	add_child(_buffs)
	_resize_slots()
	if starter_deck != null and collection.is_empty():
		collection = starter_deck.cards.duplicate()
	if auto_start:
		start_floor()
	else:
		set_process(false)


## Shuffles the whole collection, draws a fresh hand and resets energy.
func start_floor() -> void:
	_end_active_effects()
	deck = Deck.new(collection, _rng)
	_resize_slots()
	hand.clear()
	hand.resize(hand_size)
	for slot: int in hand_size:
		_cooldown_left[slot] = 0.0
		_cooldown_total[slot] = 0.0
		_draw_left[slot] = 0.0
		_put_in_slot(slot, deck.draw())
	_set_energy(max_energy if start_with_full_energy
			else minf(starting_energy + bonus_energy_next_floor, max_energy))
	bonus_energy_next_floor = 0.0
	set_process(true)
	_regen_active = true
	hand_changed.emit(hand)
	_emit_deck_counts()
	_refresh_states()


## Removes floor-long buffs and stops energy regen. Call it when the wave is cleared.
func end_floor() -> void:
	_buffs.clear()
	_end_active_effects()
	for slot: int in _jammed_left.size():
		if _jammed_left[slot] > 0.0:
			_jammed_left[slot] = 0.0
			slot_jammed_changed.emit(slot, false)
	for slot: int in _cooldown_left.size():
		if _cooldown_left[slot] > 0.0:
			_cooldown_left[slot] = 0.0
			slot_ready.emit(slot)
	for slot: int in _draw_left.size():
		if _draw_left[slot] > 0.0:
			_draw_left[slot] = 0.0
			_draw_into(slot)
	# Keep processing: a card played between floors must still finish its cooldown.
	_regen_active = false
	# Also tells the UI: hull no longer pays for cards.
	_set_energy(energy)


## The slot cannot be played for `seconds` (longest wins). Ends with the floor.
func jam_slot(slot: int, seconds: float) -> void:
	if slot < 0 or slot >= hand_size or seconds <= 0.0:
		return
	if _jammed_left.size() < hand_size:
		_resize_slots()
	var was_jammed: bool = _jammed_left[slot] > 0.0
	_jammed_left[slot] = maxf(_jammed_left[slot], seconds)
	if not was_jammed:
		slot_jammed_changed.emit(slot, true)
		_refresh_states()


func is_slot_jammed(slot: int) -> bool:
	return slot >= 0 and slot < _jammed_left.size() and _jammed_left[slot] > 0.0


func add_card_to_collection(card: CardData) -> void:
	if card == null:
		return
	collection.append(card)
	if deck != null:
		deck.add_card(card)
		_emit_deck_counts()


## Puts a card straight into a slot (debug tools, events). The old card, if
## any, goes to the discard pile. The card gets all its uses.
func set_slot_card(slot: int, card: CardData) -> void:
	if slot < 0 or slot >= hand.size():
		return
	if hand[slot] != null and deck != null:
		deck.discard(hand[slot])
	_cooldown_left[slot] = 0.0
	_draw_left[slot] = 0.0
	_put_in_slot(slot, card)
	hand_changed.emit(hand)
	_emit_deck_counts()
	_refresh_states()


func play_slot(slot: int) -> bool:
	if slot < 0 or slot >= hand.size():
		card_rejected.emit(slot, &"empty_slot")
		return false
	if is_slot_jammed(slot):
		card_rejected.emit(slot, &"jammed")
		return false
	if hand[slot] == null:
		card_rejected.emit(slot, &"drawing" if _draw_left[slot] > 0.0 else &"empty_slot")
		return false
	if _cooldown_left[slot] > 0.0:
		card_rejected.emit(slot, &"cooldown")
		return false
	var card: CardData = hand[slot]
	var cost: int = get_card_cost(card)
	var pays_hull: bool = can_pay_with_hull(card)
	if energy < float(cost) and not pays_hull:
		card_rejected.emit(slot, &"no_energy")
		return false
	var target: Node = _get_target()
	if target == null:
		card_rejected.emit(slot, &"no_target")
		return false
	if pays_hull:
		target.call(&"pay_hull", hull_payment)
	else:
		if free_plays > 0 and card.cost > cost_discount:
			free_plays -= 1
		_set_energy(energy - float(cost))
	_buffs.duration_multiplier = maxf(0.1, float(target.get(&"card_duration_multiplier"))) \
			if &"card_duration_multiplier" in target else 1.0
	card.play(target, _buffs)
	if pays_hull:
		for i: int in hull_payment_extra_plays:
			card.play(target, _buffs)
		card_paid_with_hull.emit(card, slot)
	_start_effect(card)
	_uses_left[slot] -= 1
	if _uses_left[slot] > 0:
		card_used.emit(card, slot, _uses_left[slot])
		card_played.emit(card, slot)
		if card.cooldown > 0.0:
			_cooldown_left[slot] = card.cooldown
			_cooldown_total[slot] = card.cooldown
			slot_cooldown_started.emit(slot, card.cooldown)
	else:
		# once_per_floor: out of both piles until start_floor() rebuilds the deck.
		if not card.once_per_floor:
			deck.discard(card)
		hand[slot] = null
		card_played.emit(card, slot)
		card_discarded.emit(card, slot)
		if draw_delay > 0.0 and is_processing():
			_draw_left[slot] = draw_delay
			hand_changed.emit(hand)
		else:
			_draw_into(slot)
		_emit_deck_counts()
	_refresh_states()
	return true


## Plays the card in `slot` for free and without spending one of its uses (IA
## de combate). It counts as a card played. False when the slot cannot play.
func play_free(slot: int) -> bool:
	if slot < 0 or slot >= hand.size() or hand[slot] == null or is_slot_jammed(slot):
		return false
	var target: Node = _get_target()
	if target == null:
		return false
	var card: CardData = hand[slot]
	card.play(target, _buffs)
	_start_effect(card)
	card_used.emit(card, slot, get_uses_left(slot))
	card_played.emit(card, slot)
	return true


## Gives (or with a negative amount, takes) energy, capped at max_energy.
## Also re-sends energy_changed, so call add_energy(0.0) after changing max_energy.
func add_energy(amount: float) -> void:
	_set_energy(clampf(energy + amount, 0.0, max_energy))


## What the card costs right now (base cost minus item discounts).
func get_card_cost(card: CardData) -> int:
	if card == null or free_plays > 0:
		return 0
	return maxi(0, card.cost - cost_discount)


## True when the energy is not enough but the ship can pay with hull: only
## during the floor, never the last point and never for cards that repair.
func can_pay_with_hull(card: CardData) -> bool:
	if card == null or hull_payment <= 0 or not _regen_active \
			or energy >= float(get_card_cost(card)) or card.repairs_hull():
		return false
	var ship: Player = _get_target() as Player
	return ship != null and not ship.is_dead and ship.hp > hull_payment


## The card can be paid right now, with energy or with hull.
func can_afford(card: CardData) -> bool:
	return card != null and (energy >= float(get_card_cost(card)) or can_pay_with_hull(card))


func get_buffs() -> StatBuffs:
	return _buffs


func get_slot_state(slot: int) -> SlotState:
	if slot < 0 or slot >= _slot_states.size():
		return SlotState.EMPTY
	return _slot_states[slot] as SlotState


## Uses the card in the slot has left (0 if the slot is empty).
func get_uses_left(slot: int) -> int:
	if slot < 0 or slot >= hand.size() or hand[slot] == null:
		return 0
	return _uses_left[slot]


## Seconds of cooldown left in the slot (0 = ready).
func get_slot_cooldown(slot: int) -> float:
	return _cooldown_left[slot] if slot >= 0 and slot < _cooldown_left.size() else 0.0


## Cooldown left as a fraction: 1 just played, 0 ready. For radial fills.
func get_slot_cooldown_ratio(slot: int) -> float:
	if slot < 0 or slot >= _cooldown_left.size() or _cooldown_total[slot] <= 0.0:
		return 0.0
	return clampf(_cooldown_left[slot] / _cooldown_total[slot], 0.0, 1.0)


## Draw wait left as a fraction: 1 just emptied, 0 drawn.
func get_slot_draw_ratio(slot: int) -> float:
	if slot < 0 or slot >= _draw_left.size() or draw_delay <= 0.0:
		return 0.0
	return clampf(_draw_left[slot] / draw_delay, 0.0, 1.0)


## Card effects still running: copies of {card, play_id, duration, time_left}.
## time_left and duration are CardData.DURATION_REST_OF_FLOOR (-1) for floor-long ones.
func get_active_effects() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in _active_effects:
		result.append(entry.duplicate())
	return result


func _process(delta: float) -> void:
	var changed: bool = false
	for slot: int in _jammed_left.size():
		if _jammed_left[slot] > 0.0:
			_jammed_left[slot] -= delta
			if _jammed_left[slot] <= 0.0:
				_jammed_left[slot] = 0.0
				slot_jammed_changed.emit(slot, false)
				changed = true
	for slot: int in _cooldown_left.size():
		if _cooldown_left[slot] > 0.0:
			_cooldown_left[slot] -= delta
			if _cooldown_left[slot] <= 0.0:
				_cooldown_left[slot] = 0.0
				slot_ready.emit(slot)
				changed = true
	for slot: int in _draw_left.size():
		if _draw_left[slot] > 0.0:
			_draw_left[slot] -= delta
			if _draw_left[slot] <= 0.0:
				_draw_left[slot] = 0.0
				_draw_into(slot)
				changed = true
	for i: int in range(_active_effects.size() - 1, -1, -1):
		var entry: Dictionary = _active_effects[i]
		if entry.time_left < 0.0:
			continue
		entry.time_left -= delta
		if entry.time_left <= 0.0:
			_active_effects.remove_at(i)
			card_effect_ended.emit(entry.card, entry.play_id)
	if _regen_active and energy < max_energy and seconds_per_energy > 0.0:
		_set_energy(minf(energy + delta / seconds_per_energy, max_energy))
	elif changed:
		_refresh_states()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	for slot: int in SLOT_ACTIONS.size():
		if InputMap.has_action(SLOT_ACTIONS[slot]) and event.is_action_pressed(SLOT_ACTIONS[slot]):
			play_slot(slot)
			get_viewport().set_input_as_handled()
			return


func _set_energy(value: float) -> void:
	energy = value
	energy_changed.emit(energy, max_energy)
	_refresh_states()


func _resize_slots() -> void:
	_jammed_left.resize(hand_size)
	_uses_left.resize(hand_size)
	_cooldown_left.resize(hand_size)
	_cooldown_total.resize(hand_size)
	_draw_left.resize(hand_size)
	if _slot_states.size() != hand_size:
		_slot_states.resize(hand_size)
		_slot_states.fill(SlotState.EMPTY)


## Sets the card and its uses, and tells the UI. Does not send hand_changed.
func _put_in_slot(slot: int, card: CardData) -> void:
	hand[slot] = card
	_uses_left[slot] = maxi(1, card.uses) if card != null else 0
	if card != null:
		card_drawn.emit(card, slot)


func _draw_into(slot: int) -> void:
	_put_in_slot(slot, deck.draw() if deck != null else null)
	hand_changed.emit(hand)
	_emit_deck_counts()


func _start_effect(card: CardData) -> void:
	var duration: float = _buffs.scaled_duration(card.get_effect_duration())
	if is_zero_approx(duration):
		return
	var entry: Dictionary = {
		card = card,
		play_id = _next_play_id,
		duration = duration,
		time_left = duration,
	}
	_next_play_id += 1
	_active_effects.append(entry)
	card_effect_started.emit(card, entry.play_id, duration)


func _end_active_effects() -> void:
	var ended: Array[Dictionary] = _active_effects
	_active_effects = []
	for entry: Dictionary in ended:
		card_effect_ended.emit(entry.card, entry.play_id)


func _emit_deck_counts() -> void:
	if deck != null:
		deck_counts_changed.emit(deck.draw_pile.size(), deck.discard_pile.size())


func _compute_state(slot: int) -> SlotState:
	if is_slot_jammed(slot):
		return SlotState.JAMMED
	if slot >= hand.size() or hand[slot] == null:
		return SlotState.DRAWING if _draw_left[slot] > 0.0 else SlotState.EMPTY
	if _cooldown_left[slot] > 0.0:
		return SlotState.COOLDOWN
	if not can_afford(hand[slot]):
		return SlotState.NO_ENERGY
	return SlotState.READY


## Recomputes every slot state and sends slot_state_changed for the ones that changed.
## Cheap (3 slots), so it runs on every energy change.
func _refresh_states() -> void:
	if _slot_states.size() != hand_size:
		return
	for slot: int in hand_size:
		var state: SlotState = _compute_state(slot)
		if _slot_states[slot] != state:
			_slot_states[slot] = state
			slot_state_changed.emit(slot, state)


func _get_target() -> Node:
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player")
	return _target
