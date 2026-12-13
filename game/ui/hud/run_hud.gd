class_name RunHud
extends CanvasLayer
## In-run HUD: hull, floor, loot, enemies left, items, the card hand (Q/E/R),
## energy and the boss bar. Call bind() (and bind_items()) once with the run's
## pieces; it only listens to their signals.

const KEY_HINTS: Array[String] = ["Q", "E", "R"]
## Seconds the name of a new item stays on screen.
const ITEM_TOAST_TIME: float = 3.0

var _player: Player
var _card_hand: CardHand
var _spawner: WaveSpawner
var _inventory: ItemInventory
var _toast_tween: Tween

@onready var _stats_label: Label = %StatsLabel
@onready var _enemies_label: Label = %EnemiesLabel
@onready var _items_label: Label = %ItemsLabel
@onready var _item_toast: Label = %ItemToast
@onready var _banner_label: Label = %BannerLabel
@onready var _game_over: Control = %GameOver
@onready var _game_over_label: Label = %GameOverLabel
@onready var _hand_box: HBoxContainer = %Hand
@onready var _energy_bar: ProgressBar = %EnergyBar
@onready var _boss_bar: BossBar = %BossBar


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
	_spawner.boss_spawned.connect(_boss_bar.show_boss)
	_spawner.boss_spawned.connect(_on_enemies_changed.unbind(1))
	_spawner.boss_defeated.connect(_on_enemies_changed.unbind(2))
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.focus_mode = Control.FOCUS_NONE
		view.pressed.connect(_card_hand.play_slot.bind(slot))
	_game_over.hide()
	_on_hand_changed(_card_hand.hand)
	_on_stats_changed()
	_on_enemies_changed()


func bind_items(inventory: ItemInventory) -> void:
	_inventory = inventory
	_inventory.item_added.connect(_on_items_changed.unbind(1))
	_on_items_changed()


## Shows the name and effect of a freshly taken item for a few seconds.
func show_item_toast(item: ItemData) -> void:
	_item_toast.text = "%s\n%s" % [item.display_name, item.description]
	_item_toast.modulate = item.color
	_item_toast.show()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(ITEM_TOAST_TIME)
	_toast_tween.tween_property(_item_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(_item_toast.hide)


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


func _on_items_changed() -> void:
	var names: PackedStringArray = PackedStringArray()
	for item: ItemData in _inventory.items:
		names.append(item.display_name)
	_items_label.text = "Objetos: " + ", ".join(names) if not names.is_empty() else ""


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
