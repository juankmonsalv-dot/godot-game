class_name ShipAbilityController
extends Node
## Runs the ship's own ability: listens to the "ship_ability" action (Espacio /
## clic derecho), keeps the cooldown and plays its sound. ShipLoadout adds it
## as a child of the Player, so it stops when the ship dies.

signal ability_used(ability: ShipAbility)
signal ability_ready(ability: ShipAbility)

const ACTION: StringName = &"ship_ability"
const GROUP: StringName = &"ship_ability_controller"

var ability: ShipAbility
var player: Player
## Optional: StatBuffs come from it (card-like effects); the Tanque's wave needs the spawner.
var card_hand: CardHand
var spawner: WaveSpawner

## The cooldown is multiplied by this (Refrigerante).
var cooldown_multiplier: float = 1.0
## Uses that can be stored (Reactor gemelo = 2). They recharge one at a time.
var max_charges: int = 1:
	set(value):
		value = maxi(1, value)
		_charges = clampi(_charges + value - max_charges, 0, value)
		max_charges = value

var _charges: int = 1
var _cooldown_left: float = 0.0
## Fallback when there is no CardHand (sandboxes, tests).
var _own_buffs: StatBuffs


func _ready() -> void:
	add_to_group(GROUP)
	if player == null:
		player = get_parent() as Player


func _process(delta: float) -> void:
	if _cooldown_left <= 0.0:
		return
	reduce_cooldown(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION) and not event.is_echo():
		if try_activate():
			get_viewport().set_input_as_handled()


## Uses the ability if it is ready. Returns true when it fired.
func try_activate() -> bool:
	if not is_ready() or player == null or player.is_dead:
		return false
	if not ability.activate(self):
		return false
	_charges -= 1
	if _cooldown_left <= 0.0:
		_cooldown_left = get_cooldown()
	Sfx.play_at(ability.get_sound_id(), player.global_position)
	ability_used.emit(ability)
	return true


func is_ready() -> bool:
	return ability != null and _charges > 0


func get_charges() -> int:
	return _charges


## Seconds one use takes to recharge.
func get_cooldown() -> float:
	return ability.cooldown * cooldown_multiplier if ability != null else 0.0


## Seconds until the next use is back (also while others are stored).
func get_cooldown_left() -> float:
	return _cooldown_left


## Takes seconds off the running recharge; a finished one stores a use (also Taladro:
## each kill of the charge).
func reduce_cooldown(seconds: float) -> void:
	if _cooldown_left <= 0.0 or seconds <= 0.0:
		return
	_cooldown_left -= seconds
	if _cooldown_left <= 0.0:
		_charges = mini(_charges + 1, max_charges)
		_cooldown_left = get_cooldown() if _charges < max_charges else 0.0
		ability_ready.emit(ability)


## 0 = ready (some use stored), 1 = just used.
func get_cooldown_ratio() -> float:
	if is_ready() or get_cooldown() <= 0.0:
		return 0.0
	return clampf(_cooldown_left / get_cooldown(), 0.0, 1.0)


func get_buffs() -> StatBuffs:
	if card_hand != null and card_hand.get_buffs() != null:
		return card_hand.get_buffs()
	if _own_buffs == null:
		_own_buffs = StatBuffs.new()
		_own_buffs.name = "AbilityBuffs"
		add_child(_own_buffs)
	return _own_buffs
