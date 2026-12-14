extends Node2D
## Sandbox for the card animations (F6). Q/E/R play a card (scan, use hole,
## flight to the discard tray, draw into the reader). Keys:
## 1/2/3 jam that slot for 3 s · F fill energy · Z empty energy (then try a card)
## N new floor (whole hand redrawn) · B end floor.

@onready var _card_hand: CardHand = $CardHand
@onready var _hand_view: CardHandView = %Hand
@onready var _energy_bar: ProgressBar = %EnergyBar


func _ready() -> void:
	($Hud/Margin as Control).theme = NeonUi.hud_theme()
	_card_hand.energy_changed.connect(_on_energy_changed)
	_hand_view.bind(_card_hand)
	_on_energy_changed(_card_hand.energy, _card_hand.max_energy)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			_card_hand.jam_slot(key.keycode - KEY_1, 3.0)
		KEY_F:
			_card_hand.add_energy(_card_hand.max_energy)
		KEY_Z:
			_card_hand.add_energy(-_card_hand.max_energy)
		KEY_N:
			_card_hand.start_floor()
		KEY_B:
			_card_hand.end_floor()


func _on_energy_changed(energy: float, max_energy: float) -> void:
	_energy_bar.max_value = max_energy
	_energy_bar.value = energy
