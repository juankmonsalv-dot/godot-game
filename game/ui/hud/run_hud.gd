class_name RunHud
extends CanvasLayer
## In-run HUD: hull, floor, loot, enemies left, the card hand (Q/E/R) and energy.
## Call bind() once with the run's pieces; it only listens to their signals.

const KEY_HINTS: Array[String] = ["Q", "E", "R"]

var _player: Player
var _card_hand: CardHand
var _spawner: WaveSpawner

@onready var _stats_label: Label = %StatsLabel
@onready var _enemies_label: Label = %EnemiesLabel
@onready var _banner_label: Label = %BannerLabel
@onready var _game_over: Control = %GameOver
@onready var _game_over_label: Label = %GameOverLabel
@onready var _hand_box: HBoxContainer = %Hand
@onready var _energy_bar: ProgressBar = %EnergyBar


func bind(player: Player, card_hand: CardHand, spawner: WaveSpawner) -> void:
	_player = player
	_card_hand = card_hand
	_spawner = spawner
	_player.hp_changed.connect(_on_stats_changed.unbind(2))
	GameState.loot_changed.connect(_on_stats_changed.unbind(2))
	GameState.floor_changed.connect(_on_stats_changed.unbind(1))
	_card_hand.hand_changed.connect(_on_hand_changed)
	_card_hand.energy_changed.connect(_on_energy_changed)
	_spawner.wave_started.connect(_on_enemies_changed.unbind(1))
	_spawner.squad_spawned.connect(_on_enemies_changed.unbind(2))
	_spawner.enemy_died.connect(_on_enemies_changed.unbind(3))
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.focus_mode = Control.FOCUS_NONE
		view.pressed.connect(_card_hand.play_slot.bind(slot))
	_game_over.hide()
	_on_hand_changed(_card_hand.hand)
	_on_stats_changed()
	_on_enemies_changed()


func show_banner(text: String) -> void:
	_banner_label.text = text
	_banner_label.show()


func hide_banner() -> void:
	_banner_label.hide()


func show_game_over(floor_number: int) -> void:
	_banner_label.hide()
	_game_over_label.text = "Nave destruida en el piso %d\nDinero %d · Minerales %d\n\nPulsa Enter para reintentar" % [
		floor_number, GameState.money, GameState.minerals,
	]
	_game_over.show()


func _on_stats_changed() -> void:
	_stats_label.text = "Casco %d/%d   ·   Piso %d   ·   Dinero %d   ·   Minerales %d   ·   Mazo %d cartas" % [
		_player.hp, _player.max_hp, GameState.floor_number, GameState.money, GameState.minerals,
		_card_hand.collection.size(),
	]


func _on_enemies_changed() -> void:
	_enemies_label.text = "Enemigos: %d" % _spawner.alive_count if _spawner.is_running else ""


func _on_hand_changed(hand: Array[CardData]) -> void:
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.set_card(hand[slot] if slot < hand.size() else null, KEY_HINTS[slot])
	_on_energy_changed(_card_hand.energy, _card_hand.max_energy)
	_on_stats_changed()


func _on_energy_changed(energy: float, max_energy: float) -> void:
	_energy_bar.max_value = max_energy
	_energy_bar.value = energy
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.set_playable(view.card != null and energy >= float(view.card.cost))
