class_name RunHud
extends CanvasLayer
## In-run HUD: hull, floor, loot, enemies left, items, the card hand (Q/E/R),
## energy, the boss bar and the floor event panel. Call bind() (and
## bind_items(), bind_events()) once with the run's pieces; it only listens to
## their signals.

const KEY_HINTS: Array[String] = ["Q", "E", "R"]
## Seconds the name of a new item stays on screen.
const ITEM_TOAST_TIME: float = 3.0

var _player: Player
var _card_hand: CardHand
var _spawner: WaveSpawner
var _inventory: ItemInventory
var _toast_tween: Tween
var _event_panel := EventPanel.new()

@onready var _stats_label: Label = %StatsLabel
@onready var _enemies_label: Label = %EnemiesLabel
## The items taken this run, as neon icons in their rarity mounts.
@onready var _item_strip: ItemStrip = %ItemStrip
@onready var _item_toast: Label = %ItemToast
@onready var _item_toast_icon: ItemBadge = %ItemToast/ItemToastIcon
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
	_card_hand.slot_jammed_changed.connect(_on_slot_jammed_changed)
	_game_over.hide()
	_on_hand_changed(_card_hand.hand)
	_on_stats_changed()
	_on_enemies_changed()


## Floor events: name and goal on the top right, status line, result.
func bind_events(director: EventDirector) -> void:
	director.event_started.connect(_on_event_started)
	director.event_status_changed.connect(_event_panel.set_status)
	director.event_finished.connect(_on_event_finished)


## The event panel, for events that want to show more than a status line.
func get_event_panel() -> EventPanel:
	return _event_panel


func hide_event() -> void:
	_event_panel.hide_event()


func bind_items(inventory: ItemInventory) -> void:
	_inventory = inventory
	_inventory.item_added.connect(_on_items_changed.unbind(1))
	_inventory.item_doubled.connect(_on_items_changed.unbind(1))
	_on_items_changed()


## Shows the name and effect of a freshly taken item for a few seconds.
## `doubled`: the Duplicador made it count twice.
func show_item_toast(item: ItemData, doubled: bool = false) -> void:
	_item_toast.text = "%s%s\n%s · %s" % [item.display_name, " ×2" if doubled else "",
			item.get_rarity_label(), item.description]
	# self_modulate tints only the text; the icon keeps its own colours.
	_item_toast.self_modulate = item.get_rarity_color()
	_item_toast.modulate = Color.WHITE
	_item_toast.show()
	_item_toast_icon.show_item(item)
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(ITEM_TOAST_TIME)
	_toast_tween.tween_property(_item_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(_item_toast.hide)


func _ready() -> void:
	_event_panel.name = &"EventPanel"
	add_child(_event_panel)
	# Neon look from NeonPalette (outlined text, bars, card frames).
	($Margin as Control).theme = NeonUi.hud_theme()
	_banner_label.theme = NeonUi.hud_theme()
	_banner_label.add_theme_color_override(&"font_color", NeonPalette.current().primary.lightened(0.4))
	_banner_label.add_theme_constant_override(&"outline_size", 10)


func _on_event_started(event: FloorEvent) -> void:
	_event_panel.show_event(event.data)
	_event_panel.set_status(event.status_text)


func _on_event_finished(_event_data: EventData, success: bool) -> void:
	_event_panel.show_result(success)


func _on_slot_jammed_changed(slot: int, jammed: bool) -> void:
	var views: Array[Node] = _hand_box.get_children()
	if slot < views.size():
		(views[slot] as CardView).set_jammed(jammed)


func show_banner(text: String) -> void:
	_banner_label.text = text
	_banner_label.show()
	NeonUi.pop_in(_banner_label)


func hide_banner() -> void:
	_banner_label.hide()


func show_game_over(floor_number: int) -> void:
	_banner_label.hide()
	_game_over_label.text = "Nave destruida en el piso %d\nDinero %d · Minerales %d\n\nPulsa Enter para volver al menú" % [
		floor_number, GameState.money, GameState.minerals,
	]
	_game_over.show()


func _on_stats_changed() -> void:
	_stats_label.text = "Casco %d/%d   ·   Piso %d   ·   Dinero %d   ·   Minerales %d   ·   Mazo %d cartas" % [
		_player.hp, _player.max_hp, GameState.floor_number, GameState.money, GameState.minerals,
		_card_hand.collection.size(),
	]


func _on_items_changed() -> void:
	var doubled: Array[bool] = []
	for item: ItemData in _inventory.items:
		doubled.append(_inventory.is_doubled(item.id))
	_item_strip.set_items(_inventory.items, doubled)


func _on_enemies_changed() -> void:
	_enemies_label.text = "Enemigos: %d" % _spawner.alive_count if _spawner.is_running else ""


func _on_hand_changed(hand: Array[CardData]) -> void:
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		var card: CardData = hand[slot] if slot < hand.size() else null
		view.set_card(card, KEY_HINTS[slot], _card_hand.get_card_cost(card))
		if _card_hand.is_slot_jammed(slot):
			view.set_jammed(true)
	_on_energy_changed(_card_hand.energy, _card_hand.max_energy)
	_on_stats_changed()


func _on_energy_changed(energy: float, max_energy: float) -> void:
	_energy_bar.max_value = max_energy
	_energy_bar.value = energy
	var views: Array[Node] = _hand_box.get_children()
	for slot: int in views.size():
		var view: CardView = views[slot]
		view.set_playable(view.card != null and energy >= float(_card_hand.get_card_cost(view.card)))
