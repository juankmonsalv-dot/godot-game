class_name CardHand
extends Node
## The cards the player can play during a floor: a hand of 3 slots (Q, E, R),
## energy that refills over time, and the deck behind them.
## Add it to the floor scene; it finds the ship through the "player" group.

signal hand_changed(hand: Array[CardData])
signal energy_changed(energy: float, max_energy: float)
signal card_played(card: CardData, slot: int)
## reason: &"empty_slot", &"no_energy", &"no_target", &"jammed"
signal card_rejected(slot: int, reason: StringName)
## A slot was jammed (solar storm) or works again. Jammed slots cannot be played.
signal slot_jammed_changed(slot: int, jammed: bool)

const SLOT_ACTIONS: Array[StringName] = [&"card_1", &"card_2", &"card_3"]

@export var starter_deck: CardPool
@export var hand_size: int = 3
@export var max_energy: float = 3.0
## Seconds to refill 1 energy point.
@export var seconds_per_energy: float = 3.0
@export var starting_energy: float = 1.0
## Items: every card costs this much less (never below 0). Pacto de sangre.
@export var cost_discount: int = 0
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

var _rng := RandomNumberGenerator.new()
var _buffs: StatBuffs
var _target: Node
## Seconds left jammed, per slot (0 = works).
var _jammed_left: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_buffs = StatBuffs.new()
	_buffs.name = "StatBuffs"
	add_child(_buffs)
	if starter_deck != null and collection.is_empty():
		collection = starter_deck.cards.duplicate()
	if auto_start:
		start_floor()
	else:
		set_process(false)


## Shuffles the whole collection, draws a fresh hand and resets energy.
func start_floor() -> void:
	deck = Deck.new(collection, _rng)
	hand.clear()
	hand.resize(hand_size)
	for slot: int in hand_size:
		hand[slot] = deck.draw()
	_set_energy(max_energy if start_with_full_energy
			else minf(starting_energy + bonus_energy_next_floor, max_energy))
	bonus_energy_next_floor = 0.0
	set_process(true)
	hand_changed.emit(hand)


## Removes floor-long buffs and stops energy regen. Call it when the wave is cleared.
func end_floor() -> void:
	_buffs.clear()
	for slot: int in _jammed_left.size():
		if _jammed_left[slot] > 0.0:
			_jammed_left[slot] = 0.0
			slot_jammed_changed.emit(slot, false)
	set_process(false)


## The slot cannot be played for `seconds` (longest wins). Ends with the floor.
func jam_slot(slot: int, seconds: float) -> void:
	if slot < 0 or slot >= hand_size or seconds <= 0.0:
		return
	if _jammed_left.size() < hand_size:
		_jammed_left.resize(hand_size)
	var was_jammed: bool = _jammed_left[slot] > 0.0
	_jammed_left[slot] = maxf(_jammed_left[slot], seconds)
	if not was_jammed:
		slot_jammed_changed.emit(slot, true)


func is_slot_jammed(slot: int) -> bool:
	return slot >= 0 and slot < _jammed_left.size() and _jammed_left[slot] > 0.0


func add_card_to_collection(card: CardData) -> void:
	if card == null:
		return
	collection.append(card)
	if deck != null:
		deck.add_card(card)


func play_slot(slot: int) -> bool:
	if slot < 0 or slot >= hand.size() or hand[slot] == null:
		card_rejected.emit(slot, &"empty_slot")
		return false
	if is_slot_jammed(slot):
		card_rejected.emit(slot, &"jammed")
		return false
	var card: CardData = hand[slot]
	var cost: int = get_card_cost(card)
	if energy < float(cost):
		card_rejected.emit(slot, &"no_energy")
		return false
	var target: Node = _get_target()
	if target == null:
		card_rejected.emit(slot, &"no_target")
		return false
	_set_energy(energy - float(cost))
	card.play(target, _buffs)
	deck.discard(card)
	hand[slot] = deck.draw()
	card_played.emit(card, slot)
	hand_changed.emit(hand)
	return true


## Gives (or with a negative amount, takes) energy, capped at max_energy.
## Also re-sends energy_changed, so call add_energy(0.0) after changing max_energy.
func add_energy(amount: float) -> void:
	_set_energy(clampf(energy + amount, 0.0, max_energy))


## What the card costs right now (base cost minus item discounts).
func get_card_cost(card: CardData) -> int:
	return maxi(0, card.cost - cost_discount) if card != null else 0


func get_buffs() -> StatBuffs:
	return _buffs


func _process(delta: float) -> void:
	for slot: int in _jammed_left.size():
		if _jammed_left[slot] > 0.0:
			_jammed_left[slot] -= delta
			if _jammed_left[slot] <= 0.0:
				_jammed_left[slot] = 0.0
				slot_jammed_changed.emit(slot, false)
	if energy < max_energy and seconds_per_energy > 0.0:
		_set_energy(minf(energy + delta / seconds_per_energy, max_energy))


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


func _get_target() -> Node:
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player")
	return _target
