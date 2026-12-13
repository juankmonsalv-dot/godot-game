extends Node2D
## Test scene for cards: play the hand with Q/E/R, then end the floor
## (Enter or the button) to see the reward screen.

const KEY_HINTS: Array[String] = ["Q", "E", "R"]

@export var reward_pool: CardPool

var _rng := RandomNumberGenerator.new()
var _money: int = 0
var _minerals: int = 0
var _floor: int = 1

@onready var _player: Node2D = $FakePlayer
@onready var _card_hand: CardHand = $CardHand
@onready var _reward_screen: RewardScreen = $RewardScreen
@onready var _stats_label: Label = %StatsLabel
@onready var _energy_bar: ProgressBar = %EnergyBar
@onready var _hand_box: HBoxContainer = %Hand
@onready var _end_floor_button: Button = %EndFloorButton


func _enter_tree() -> void:
	# Until Architecture adds these actions to project.godot (issue #3).
	_ensure_key_action(&"card_1", KEY_Q)
	_ensure_key_action(&"card_2", KEY_E)
	_ensure_key_action(&"card_3", KEY_R)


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
		view.set_playable(view.card != null and energy >= float(view.card.cost))


func _refresh_stats() -> void:
	_stats_label.text = "Piso %d   Mazo %d cartas   Dinero %d   Minerales %d\nCasco %d/%d   Velocidad de ataque %.2f   Daño %d   Movimiento %.0f   Balas %.0f   Mejoras activas %d" % [
		_floor, _card_hand.collection.size(), _money, _minerals,
		_player.hp, _player.max_hp, _player.attack_speed, _player.damage,
		_player.move_speed, _player.projectile_speed, _card_hand.get_buffs().get_active_count(),
	]


static func _ensure_key_action(action: StringName, key: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)
