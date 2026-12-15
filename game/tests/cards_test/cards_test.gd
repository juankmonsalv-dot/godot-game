extends Node2D
## Test scene for cards (F6): play the hand with Q/E/R and watch the ship's
## stats change, then end the floor (Enter or the button) to see the reward screen.

const KEY_HINTS: Array[String] = ["Q", "E", "R"]

@export var reward_pool: CardPool

var _rng := RandomNumberGenerator.new()
var _money: int = 0
var _minerals: int = 0
var _floor: int = 1
var _slots_text: String = ""

@onready var _player: Player = $Player
@onready var _card_hand: CardHand = $CardHand
@onready var _reward_screen: RewardScreen = $RewardScreen
@onready var _stats_label: Label = %StatsLabel
@onready var _energy_bar: ProgressBar = %EnergyBar
@onready var _hand_box: HBoxContainer = %Hand
@onready var _end_floor_button: Button = %EndFloorButton


func _ready() -> void:
	_rng.randomize()
	_card_hand.hand_changed.connect(_on_hand_changed)
	_card_hand.energy_changed.connect(_on_energy_changed)
	_card_hand.card_played.connect(_on_card_played)
	_card_hand.get_buffs().buffs_changed.connect(_refresh_stats)
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.focus_mode = Control.FOCUS_NONE
		view.pressed.connect(_card_hand.play_slot.bind(slot))
	_reward_screen.reward_claimed.connect(_on_reward_claimed)
	_end_floor_button.pressed.connect(_end_floor)
	_on_hand_changed(_card_hand.hand)
	_refresh_stats()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") and not _reward_screen.visible:
		_end_floor()
		get_viewport().set_input_as_handled()


func _end_floor() -> void:
	_card_hand.end_floor()
	_end_floor_button.disabled = true
	_reward_screen.show_reward(reward_pool, 10 + 5 * _floor, 2 + _floor, _rng)


func _on_reward_claimed(card: CardData, money: int, minerals: int) -> void:
	_card_hand.add_card_to_collection(card)
	_money += money
	_minerals += minerals
	_floor += 1
	_end_floor_button.disabled = false
	_card_hand.start_floor()
	_refresh_stats()


func _on_card_played(_card: CardData, _slot: int) -> void:
	_refresh_stats()


func _on_hand_changed(hand: Array[CardData]) -> void:
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.set_card(hand[slot] if slot < hand.size() else null, KEY_HINTS[slot])
	_on_energy_changed(_card_hand.energy, _card_hand.max_energy)


func _on_energy_changed(energy: float, max_energy: float) -> void:
	_energy_bar.max_value = max_energy
	_energy_bar.value = energy
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.set_playable(_card_hand.get_slot_state(slot) == CardHand.SlotState.READY)


func _process(_delta: float) -> void:
	_refresh_slots()


## Plain text line per slot: uses left, cooldown and state (the animated hand
## lives in the HUD; this keeps the mechanics readable here).
func _refresh_slots() -> void:
	var lines: PackedStringArray = []
	for slot: int in _card_hand.hand_size:
		var card: CardData = _card_hand.hand[slot] if slot < _card_hand.hand.size() else null
		var state: String = CardHand.SlotState.keys()[_card_hand.get_slot_state(slot)]
		var text: String = "%s: %s" % [KEY_HINTS[slot], card.display_name if card != null else "—"]
		if card != null:
			text += "  usos %d/%d" % [_card_hand.get_uses_left(slot), card.uses]
		if _card_hand.get_slot_cooldown(slot) > 0.0:
			text += "  recarga %.1f s" % _card_hand.get_slot_cooldown(slot)
		lines.append("%s  [%s]" % [text, state])
	var active: PackedStringArray = []
	for entry: Dictionary in _card_hand.get_active_effects():
		var left: float = entry.time_left
		active.append("%s %s" % [(entry.card as CardData).display_name, "piso" if left < 0.0 else "%.1f s" % left])
	_slots_text = "\n".join(lines) + "\nActivas: " + (", ".join(active) if not active.is_empty() else "ninguna")
	_refresh_stats()


func _refresh_stats() -> void:
	_stats_label.text = "Piso %d   Mazo %d cartas   Dinero %d   Minerales %d\nCasco %d/%d   Velocidad de ataque %.2f   Daño %.2f   Movimiento %.0f   Balas %.0f   Mejoras activas %d" % [
		_floor, _card_hand.collection.size(), _money, _minerals,
		_player.hp, _player.max_hp, _player.attack_speed, _player.damage,
		_player.move_speed, _player.projectile_speed, _card_hand.get_buffs().get_active_count(),
	] + "\n" + _slots_text

