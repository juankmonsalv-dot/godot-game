class_name RunHud
extends CanvasLayer
## In-run HUD: hull, floor, loot, enemies left, items, the card hand (Q/E/R),
## energy, the boss bar and the floor event panel. Call bind() (and
## bind_items(), bind_events()) once with the run's pieces; it only listens to
## their signals.

## Seconds the name of a new item stays on screen.
const ITEM_TOAST_TIME: float = 3.0
const BOSS_BAR_SCENE: PackedScene = preload("res://ui/hud/boss_bar.tscn")
const PARTNER_BAR_GAP: float = 62.0
## Height of the item toast's icon, over its text, with a margin.
const TOAST_ICON_ROOM: float = 92.0

var _player: Player
var _card_hand: CardHand
var _spawner: WaveSpawner
var _inventory: ItemInventory
var _toast_tween: Tween
var _energy_tween: Tween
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
@onready var _hand_view: CardHandView = %Hand
@onready var _energy_bar: EnergyCells = %EnergyBar
@onready var _boss_bar: BossBar = %BossBar
@onready var _help_label: Label = %HelpLabel
## Where the scene puts the item toast.
@onready var _toast_top: float = _item_toast.position.y
var _minimap := Minimap.new()
## Second bar, for the partner of a boss (created then).
var _partner_bar: BossBar


func bind(player: Player, card_hand: CardHand, spawner: WaveSpawner) -> void:
	_player = player
	_card_hand = card_hand
	_spawner = spawner
	_player.hp_changed.connect(_on_stats_changed.unbind(2))
	_player.shield_changed.connect(_on_stats_changed.unbind(2))
	GameState.loot_changed.connect(_on_stats_changed.unbind(2))
	GameState.floor_changed.connect(_on_stats_changed.unbind(1))
	_card_hand.hand_changed.connect(_on_stats_changed.unbind(1))
	_card_hand.energy_changed.connect(_on_energy_changed)
	_spawner.wave_started.connect(_on_enemies_changed.unbind(1))
	_spawner.squad_spawned.connect(_on_enemies_changed.unbind(2))
	_spawner.enemy_died.connect(_on_enemies_changed.unbind(3))
	_spawner.boss_spawned.connect(_show_boss)
	_spawner.boss_spawned.connect(_on_enemies_changed.unbind(1))
	_spawner.boss_defeated.connect(_on_enemies_changed.unbind(2))
	# The animated hand listens to the CardHand by itself (draw, use, cooldown...).
	_hand_view.bind(_card_hand)
	_hand_view.card_rejected.connect(_on_card_rejected)
	_game_over.hide()
	_on_energy_changed(_card_hand.energy, _card_hand.max_energy)
	_on_stats_changed()
	_on_enemies_changed()


## A boss that arrives while another one stands gets its own bar, under the first.
func _show_boss(boss: Boss) -> void:
	if not _boss_bar.is_busy():
		_boss_bar.show_boss(boss)
		return
	if _partner_bar == null:
		_partner_bar = BOSS_BAR_SCENE.instantiate() as BossBar
		_partner_bar.theme = _boss_bar.theme
		_boss_bar.add_sibling(_partner_bar)
		_partner_bar.position.y += PARTNER_BAR_GAP
	_partner_bar.show_boss(boss)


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
	if item.is_cursed():
		_item_toast.text += "\nMaldición: %s" % item.get_curse_text()
	# self_modulate tints only the text; the icon keeps its own colours.
	_item_toast.self_modulate = item.get_rarity_color()
	_item_toast.modulate = Color.WHITE
	_item_toast.show()
	_item_toast_icon.show_item(item)
	_place_item_toast()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(ITEM_TOAST_TIME)
	_toast_tween.tween_property(_item_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(_item_toast.hide)


## The toast goes under the banner and the boss bars when they are on screen.
func _place_item_toast() -> void:
	var top: float = _toast_top
	if _banner_label.visible:
		top = maxf(top, _banner_label.position.y + _banner_label.get_combined_minimum_size().y + TOAST_ICON_ROOM)
	for bar: BossBar in [_boss_bar, _partner_bar]:
		if bar != null and bar.visible:
			top = maxf(top, bar.position.y + bar.size.y + TOAST_ICON_ROOM)
	_item_toast.position.y = top


## The badge of the ship's ability, under the texts and the item rows of the top left corner.
func add_ability_indicator(indicator: AbilityIndicator) -> void:
	indicator.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_help_label.add_sibling(indicator)


## Radar of the top right corner (enemies, portals, ship).
func bind_minimap(arena: Arena, route: RouteDirector) -> void:
	_minimap.bind(_player, _spawner, arena, route)


func set_elite_floor(is_elite: bool) -> void:
	_minimap.elite_floor = is_elite


func _ready() -> void:
	_minimap.name = &"Minimap"
	add_child(_minimap)
	get_tree().node_added.connect(_on_node_added)
	_event_panel.name = &"EventPanel"
	add_child(_event_panel)
	# Neon look from NeonPalette (outlined text, bars, card frames).
	# Neon colours and the pixel font on every panel of the HUD.
	for child: Node in get_children():
		if child is Control:
			(child as Control).theme = NeonUi.hud_theme()
	_banner_label.add_theme_color_override(&"font_color", NeonPalette.current().primary.lightened(0.4))
	_banner_label.add_theme_constant_override(&"outline_size", 10)


## Every item on the floor gets a faint arrow and a minimap icon.
func _on_node_added(node: Node) -> void:
	var pickup := node as ItemPickup
	if pickup != null:
		_add_pickup_indicator.call_deferred(pickup)


func _add_pickup_indicator(pickup: ItemPickup) -> void:
	if not is_instance_valid(pickup) or not pickup.is_inside_tree():
		return
	var indicator := OffscreenIndicator.new()
	indicator.target = pickup
	indicator.color = pickup.item.get_rarity_color() if pickup.item != null else Color.WHITE
	indicator.label = "Objeto"
	add_child(indicator)
	pickup.tree_exited.connect(indicator.queue_free)


func _on_event_started(event: FloorEvent) -> void:
	_event_panel.show_event(event.data)
	_event_panel.set_status(event.status_text)


func _on_event_finished(_event_data: EventData, success: bool) -> void:
	_event_panel.show_result(success)


func show_banner(text: String) -> void:
	_banner_label.text = text
	_banner_label.show()
	NeonUi.pop_in(_banner_label)
	if _item_toast.visible:
		_place_item_toast()


func hide_banner() -> void:
	_banner_label.hide()


## The banner on screen ("" when hidden).
func get_banner_text() -> String:
	return _banner_label.text if _banner_label.visible else ""


func show_game_over(floor_number: int) -> void:
	_banner_label.hide()
	_game_over_label.text = "Nave destruida · Piso %d\n$%d · Min %d\n\nEnter: menú" % [
		floor_number, GameState.money, GameState.minerals,
	]
	_game_over.show()


func _on_stats_changed() -> void:
	var shield: PlayerShield = _player.get_shield()
	var shield_text: String = " · Escudo %d/%d" % [shield.points, shield.capacity] if shield != null else ""
	_stats_label.text = "Casco %d/%d%s · Piso %d · $%d · Min %d" % [
		_player.hp, _player.max_hp, shield_text, GameState.floor_number, GameState.money, GameState.minerals,
	]


func _on_items_changed() -> void:
	var doubled: Array[bool] = []
	for item: ItemData in _inventory.items:
		doubled.append(_inventory.is_doubled(item.id))
	_item_strip.set_items(_inventory.items, doubled)


func _on_enemies_changed() -> void:
	_enemies_label.text = "Enemigos %d" % _spawner.alive_count if _spawner.is_running else ""


func _on_energy_changed(energy: float, max_energy: float) -> void:
	_energy_bar.set_energy(energy, max_energy)


## Not enough energy: the energy bar blinks red so the player looks at it.
func _on_card_rejected(_slot: int, reason: StringName) -> void:
	if reason != &"no_energy":
		return
	if _energy_tween != null:
		_energy_tween.kill()
	var danger: Color = NeonPalette.current().danger
	_energy_tween = create_tween()
	for i: int in 2:
		_energy_tween.tween_property(_energy_bar, "modulate", danger.lightened(0.3), 0.07)
		_energy_tween.tween_property(_energy_bar, "modulate", Color.WHITE, 0.12)
