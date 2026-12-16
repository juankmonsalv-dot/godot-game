extends Node2D
## MVP run: the ship fights one wave per floor, plays cards with Q/E/R,
## picks a card reward after each wave, then flies into one of the passive
## items that appear in the arena, which starts the next floor.
## Boss floors pay double and offer one more item, one of them rare.
## Floors loop when the list ends. Main scene (F5).
## Enemies killed by the ship sometimes drop scrap (money) to pick up.
## Items can multiply floor rewards and give extra items after a boss
## (ItemInventory.money_multiplier, minerals_multiplier, boss_bonus_items).
## Some floors bring an event (EventDirector): hazards, objectives, encounters.
## A successful event adds its EventReward to the floor's loot and item offer.
## Items can change events: more of them, more money, money when one fails.
## Some floors open with a decision event (DecisionDirector): a text with
## choices whose consequences change the run and the next floors.
## Route (RunMap + RouteDirector): each stage has a hidden map. During a wave,
## signals (beacons) of the next places appear; capturing one reveals it. At the
## end of the floor a portal opens per next place ("?" when unknown) and the
## ship flies into one. The star map item shows everything (M).
## Places: wave, elite wave, event, decision, shop, and the boss at the end of
## the stage. Decision and shop nodes have no wave (no card reward or item offer).
## Workshop nodes (repair the hull or upgrade a card) and treasure nodes (a
## free item to fly into) have no wave either.
## Without a RunMap node the run plays the old way (floor after floor, random
## events and decisions).

const SPAWN_MARGIN: float = 48.0

@export var floors: Array[WaveData] = []
@export var reward_pool: CardPool
@export var item_pool: ItemPool
## Items to choose from after each floor (the player takes one).
@export var items_per_offer: int = 2
## Seconds between picking a reward and the next wave.
@export var floor_start_delay: float = 1.5
## Loot multiplier after beating a boss.
@export var boss_loot_multiplier: int = 2

@export_group("Route map")
## The event played on shop nodes (the merchant). Event nodes never pick it.
@export var shop_event: EventData
## Elite nodes: the floor's wave, harder, with variants.
@export_range(1.0, 5.0) var elite_health_multiplier: float = 1.5
@export_range(1.0, 5.0) var elite_damage_multiplier: float = 1.25
@export_range(0.0, 1.0) var elite_affix_chance: float = 0.4
@export var elite_affixes: Array[EnemyAffix] = []
## Extra loot of an elite node (added like an event reward).
@export var elite_reward: EventReward
## Workshop node rules (repair amount, card upgrade).
@export var workshop: Workshop = preload("res://data/map/workshop.tres")
## Treasure node: free items laid in the arena (the player takes one).
@export_range(1, 3) var treasure_items: int = 1
## Lowest rarity of a treasure item (falls back to any when none is left).
@export var treasure_min_rarity: ItemData.Rarity = ItemData.Rarity.UPGRADE

var _rng := RandomNumberGenerator.new()
## Guarantees a rare card reward after a few offers without one (this run only).
var _card_pity := CardRarityPity.new()
var _is_game_over: bool = false
var _beat_boss: bool = false
## Bonus earned by this floor's event (null = none or failed).
var _event_reward: EventReward
## This floor's event (null = none) and whether it succeeded.
var _floor_event: EventData
var _event_succeeded: bool = false
## Duplicador: items to choose from after the current pick (empty = none).
var _pending_duplicate: Array[ItemData] = []
## The item offer on screen is the Duplicador's choice.
var _choosing_duplicate: bool = false
## Chance of a random event before items add to it.
var _base_event_chance: float = 0.0
## Map node being played (null = no map).
var _node: MapNode
var _last_node_event_id: StringName = &""
## Created the first time a workshop node is played.
var _workshop_screen: WorkshopScreen

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _card_hand: CardHand = $CardHand
@onready var _hud: RunHud = $RunHud
@onready var _reward_screen: RewardScreen = $RewardScreen
@onready var _inventory: ItemInventory = $ItemInventory
@onready var _item_offer: ItemOffer = $ItemOffer
@onready var _scrap: ScrapField = $ScrapField
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _events: EventDirector = $EventDirector
@onready var _camera: RunCamera = $Camera
@onready var _decisions: DecisionDirector = $DecisionDirector
@onready var _condition_list: ConditionList = $ConditionList
@onready var _map: RunMap = get_node_or_null(^"RunMap") as RunMap
@onready var _route: RouteDirector = get_node_or_null(^"RouteDirector") as RouteDirector


func _ready() -> void:
	_rng.randomize()
	GameState.reset()
	PixelShipArt.warm_up(get_tree())  # bake the pixel art ships a few frames ahead of the waves
	_apply_arena_bounds(_arena.get_bounds())
	_arena.bounds_changed.connect(_apply_arena_bounds)
	_item_offer.item_chosen.connect(_on_item_chosen)
	_inventory.duplicate_requested.connect(_on_duplicate_requested)
	_spawner.themes_enabled = true
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	_spawner.enemy_died.connect(_on_enemy_died)
	_scrap.target = _player
	_player.died.connect(_on_player_died)
	_reward_screen.reward_claimed.connect(_on_reward_claimed)
	_base_event_chance = _events.event_chance
	_events.event_finished.connect(_on_event_finished)
	_hud.bind(_player, _card_hand, _spawner)
	_hud.bind_items(_inventory)
	_hud.bind_minimap(_arena, _route)
	_bind_events()
	_hud.bind_events(_events)
	_condition_list.bind(_decisions)
	if _map != null:
		# Random decisions and events come from map nodes now (items can still
		# add a chance of a random event on wave nodes).
		_base_event_chance = 0.0
		_decisions.chance = 0.0
	_start_floor()


func _bind_events() -> void:
	var context: EventContext = _events.context
	context.player = _player
	context.spawner = _spawner
	context.card_hand = _card_hand
	context.inventory = _inventory
	context.item_pool = item_pool
	context.reward_pool = reward_pool
	context.scrap_field = _scrap
	context.hud = _hud
	context.arena = _arena
	context.arena_bounds = _arena.get_bounds()
	context.camera = _camera
	context.screen_size = get_viewport_rect().size


## Events can move or resize the arena (the chase, the hunt): squads and the
## item offer follow it.
func _apply_arena_bounds(bounds: Rect2) -> void:
	_spawner.spawn_bounds = bounds.grow(-SPAWN_MARGIN)
	_item_offer.bounds = bounds.grow(-SPAWN_MARGIN * 2.0)
	if _events != null:
		_events.context.arena_bounds = bounds


func _unhandled_input(event: InputEvent) -> void:
	if not _is_game_over:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Game.change_screen("main_menu")


func _start_floor() -> void:
	if floors.is_empty():
		push_error("Run: no floors assigned")
		return
	_node = null
	if _map != null:
		_node = await _map.choose_next(floors, GameState.floor_number)
		if _is_game_over or not is_inside_tree():
			return
	var type: MapNode.Type = _node.type if _node != null else MapNode.Type.COMBAT
	if _node == null:
		await _decisions.run_before_floor(GameState.floor_number)
	elif type == MapNode.Type.DECISION:
		if await _decisions.run_before_floor(GameState.floor_number, true):
			_finish_peaceful_floor()
			return
		type = MapNode.Type.COMBAT  # No decision left for this floor: a plain wave.
	if _is_game_over:
		return
	var wave: WaveData = _get_floor_wave()
	var event: EventData = null
	match type:
		MapNode.Type.SHOP:
			if await _visit_shop(wave):
				_finish_peaceful_floor()
				return
			event = shop_event  # No shop screen in this scene: the merchant event.
			if event == null:
				type = MapNode.Type.COMBAT
		MapNode.Type.EVENT:
			event = _pick_node_event(wave)
		MapNode.Type.ELITE:
			wave = _make_elite(wave)
		MapNode.Type.WORKSHOP:
			await _run_workshop()
			_finish_peaceful_floor()
			return
		MapNode.Type.TREASURE:
			_open_treasure()
			return
	if type == MapNode.Type.EVENT and event == null:
		type = MapNode.Type.COMBAT  # Nothing fits this floor: a plain wave.
	# Shops have no enemies: conditions (harder next floor, more loot) wait for a real wave.
	if type != MapNode.Type.SHOP:
		if _map != null:
			wave = _map.modify_wave(_node, wave)
		wave = _decisions.apply_to_wave(wave)
		if type == MapNode.Type.COMBAT or type == MapNode.Type.BOSS:
			_events.event_chance = clampf(_base_event_chance + _inventory.event_chance_bonus, 0.0, 1.0)
			event = _events.choose_event(wave, GameState.floor_number)
	if _node != null and type != _node.type:
		_node.type = type
	_floor_event = event
	_event_succeeded = false
	_hud.set_elite_floor(type == MapNode.Type.ELITE)
	var title: String = "Etapa %d · Piso %d" % [wave.stage, GameState.floor_number]
	if _node != null and (type == MapNode.Type.ELITE or type == MapNode.Type.SHOP):
		title = "%s\n%s" % [title, _node.get_display_name()]
	if wave.has_boss():
		title = "%s · Jefe: %s" % [title, wave.boss.display_name]
	if event != null and type != MapNode.Type.SHOP:
		title = "%s · %s" % [title, event.display_name]
	_hud.show_banner(title)
	await get_tree().create_timer(floor_start_delay).timeout
	if _is_game_over:
		return
	if type != MapNode.Type.SHOP:
		_card_hand.start_floor()
	_events.start_floor(wave, event)
	if _route != null and _map != null and type != MapNode.Type.SHOP and not RunMap.auto_pick:
		# Signals of the next places: capture them during the wave to see the portals.
		_route.start_beacons(_map.get_next_nodes())


## The event of an event node: any event that fits the floor except the shop's.
func _pick_node_event(wave: WaveData) -> EventData:
	if _events.forced_event != null:
		return _events.forced_event
	if _events.event_pool == null:
		return null
	var excluded: Array[StringName] = []
	if shop_event != null:
		excluded.append(shop_event.id)
	var event: EventData = _events.event_pool.pick_excluding(GameState.floor_number, wave, _rng,
			excluded, _last_node_event_id)
	if event != null:
		_last_node_event_id = event.id
	return event


## A copy of the floor's wave with the elite multipliers and variants.
func _make_elite(wave: WaveData) -> WaveData:
	var elite: WaveData = wave.duplicate() as WaveData
	elite.enemy_health_multiplier *= elite_health_multiplier
	elite.enemy_damage_multiplier *= elite_damage_multiplier
	if not elite_affixes.is_empty():
		elite.affix_chance = minf(1.0, elite.affix_chance + elite_affix_chance)
		if elite.affixes.is_empty():
			elite.affixes = elite_affixes.duplicate()
	return elite


## Workshop node: the game pauses while the player repairs or upgrades a card.
func _run_workshop() -> void:
	if workshop == null:
		return
	if _workshop_screen == null:
		_workshop_screen = WorkshopScreen.new()
		_workshop_screen.name = "WorkshopScreen"
		add_child(_workshop_screen)
	var was_paused: bool = get_tree().paused
	get_tree().paused = true
	_workshop_screen.open(workshop, _player, _card_hand)
	await _workshop_screen.finished
	get_tree().paused = was_paused
	if not _is_game_over and _workshop_screen.last_message != "":
		_hud.show_banner(_workshop_screen.last_message)


## Treasure node: no wave, the floor is done at once and a free item waits in
## the arena. Picking it starts the next floor (_on_item_chosen).
func _open_treasure() -> void:
	if _map != null and _node != null:
		_map.floor_finished.emit(_node, true)
	GameState.advance_floor()
	if item_pool == null:
		_start_floor()
		return
	var owned: Array[StringName] = _inventory.get_owned_ids()
	var stage: int = _get_floor_wave().stage
	var count: int = treasure_items + _inventory.treasure_bonus_items
	var choices: Array[ItemData] = item_pool.pick_random(count, _rng, owned, treasure_min_rarity, stage)
	if choices.is_empty():
		choices = item_pool.pick_random(count, _rng, owned, ItemData.Rarity.FILLER, stage)
	if choices.is_empty():
		_start_floor()
		return
	_hud.show_banner("Tesoro: recoge el objeto" if choices.size() == 1
			else "Tesoro: recoge un objeto gratis")
	_item_offer.offer(choices, _player.global_position)


## Decision and shop nodes: no reward screen or item offer, straight to the map.
func _finish_peaceful_floor() -> void:
	if _is_game_over:
		return
	if _map != null and _node != null:
		_map.floor_finished.emit(_node, true)
	GameState.advance_floor()
	_start_floor()


## Shop nodes: the shop screen (Shop node), game paused until the player
## leaves. False when the scene has no Shop.
func _visit_shop(wave: WaveData) -> bool:
	var shop: Shop = get_node_or_null(^"Shop") as Shop
	if shop == null:
		return false
	get_tree().paused = true
	await shop.visit(GameState.floor_number, wave.stage)
	if is_inside_tree():
		get_tree().paused = false
	return true


func _get_floor_wave() -> WaveData:
	return floors[(GameState.floor_number - 1) % floors.size()]


func _on_wave_started(_wave: WaveData) -> void:
	_hud.hide_banner()
	var theme: EnemyTheme = _spawner.current_theme
	if theme != null:
		var text: String = "Flota: %s" % theme.display_name
		_hud.show_banner(text)
		await get_tree().create_timer(2.5).timeout
		if _hud.get_banner_text() == text:
			_hud.hide_banner()


func _on_wave_cleared(_wave: WaveData) -> void:
	if _is_game_over:
		return
	if _route != null:
		_route.stop_beacons()
	if _node != null and _node.type == MapNode.Type.SHOP:
		_events.end_floor()
		_floor_event = null
		_hud.hide_banner()
		_finish_peaceful_floor()
		return
	_event_reward = _decisions.end_floor(_events.end_floor())
	if _map != null and _node != null:
		_map.floor_finished.emit(_node, true)
	if _node != null and _node.type == MapNode.Type.ELITE and elite_reward != null:
		var reward: EventReward = elite_reward.duplicate() as EventReward
		reward.bonus_items += _inventory.elite_bonus_items
		reward.merge(_event_reward)
		_event_reward = reward
	_card_hand.end_floor()
	var floor_number: int = GameState.floor_number
	_beat_boss = _get_floor_wave().has_boss() and (_node == null or _node.type == MapNode.Type.BOSS)
	var multiplier: float = float(boss_loot_multiplier if _beat_boss else 1)
	var extra_money: int = 0
	var extra_minerals: int = 0
	var event_money_factor: float = 1.0
	if _event_reward != null:
		multiplier *= _event_reward.loot_multiplier
		extra_money = _event_reward.money
		extra_minerals = _event_reward.minerals
		_grant_bonus_cards(_event_reward.bonus_cards)
	if _floor_event != null:
		if _event_succeeded:
			event_money_factor = _inventory.event_money_multiplier
		else:
			extra_money += _inventory.failed_event_money
	_floor_event = null
	get_tree().paused = true
	var money: int = roundi((float(10 + 5 * floor_number) * multiplier * _inventory.money_multiplier
			+ float(extra_money)) * event_money_factor)
	var minerals: int = roundi(float(2 + floor_number) * multiplier * _inventory.minerals_multiplier) + extra_minerals
	_reward_screen.show_reward(reward_pool, money, minerals, _rng, CardPool.progress_for_floor(floor_number),
			_card_pity)


## Event reward: random cards from the reward pool, straight into the deck.
func _grant_bonus_cards(count: int) -> void:
	if reward_pool == null or count <= 0:
		return
	for card: CardData in reward_pool.pick_random(count, _rng, CardPool.progress_for_floor(GameState.floor_number)):
		_card_hand.add_card_to_collection(card)


func _on_reward_claimed(card: CardData, money: int, minerals: int) -> void:
	get_tree().paused = false
	_card_hand.add_card_to_collection(card)
	GameState.add_loot(money, minerals)
	GameState.advance_floor()
	if not _offer_items():
		_start_floor()


## Lays out the item choice. Returns false when there is nothing left to offer.
func _offer_items() -> bool:
	if item_pool == null or items_per_offer <= 0:
		return false
	var owned: Array[StringName] = _inventory.get_owned_ids()
	var choices: Array[ItemData] = []
	# The floor already advanced: use the stage of the floor that comes next.
	var stage: int = _get_floor_wave().stage
	if _beat_boss and _inventory.boss_bonus_items > 0:
		_grant_bonus_items(_inventory.boss_bonus_items, owned)
		owned = _inventory.get_owned_ids()
	if _beat_boss:
		# Boss reward: one key/legendary item (if any is left) plus the usual choice.
		choices = item_pool.pick_boss(1, _rng, owned)
		for item: ItemData in choices:
			owned.append(item.id)
	if _event_reward != null and _event_reward.bonus_items > 0:
		# Event reward: extra items of at least the reward's rarity when possible.
		var bonus: Array[ItemData] = item_pool.pick_random(
				_event_reward.bonus_items, _rng, owned, _event_reward.bonus_item_min_rarity, stage,
				_legendaries_left(choices))
		for item: ItemData in bonus:
			owned.append(item.id)
		choices.append_array(bonus)
	var count: int = items_per_offer + (1 if _beat_boss else 0) - choices.size()
	if _event_reward != null:
		count += _event_reward.bonus_items
	choices.append_array(item_pool.pick_random(maxi(0, count), _rng, owned, ItemData.Rarity.FILLER,
			stage, _legendaries_left(choices)))
	_event_reward = null
	if choices.is_empty():
		return false
	_hud.show_banner("Jefe: recoge un objeto" if _beat_boss else "Recoge un objeto")
	_item_offer.offer(choices, _player.global_position)
	return true


## At most one legendary per item offer: 1 if `choices` has none yet, else 0.
func _legendaries_left(choices: Array[ItemData]) -> int:
	for item: ItemData in choices:
		if item.rarity == ItemData.Rarity.LEGENDARY:
			return 0
	return 1


## Boss loot items: free key/legendary items, added straight to the inventory.
func _grant_bonus_items(count: int, owned: Array[StringName]) -> void:
	for item: ItemData in item_pool.pick_boss(count, _rng, owned, count):
		_inventory.add_item(item)
		_hud.show_item_toast(item)


func _on_event_finished(_event_data: EventData, success: bool) -> void:
	_event_succeeded = success


func _on_enemy_died(_enemy_data: EnemyData, death_position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		_scrap.drop_from_kill(death_position)


func _on_item_chosen(item: ItemData) -> void:
	if _choosing_duplicate:
		_choosing_duplicate = false
		_inventory.duplicate_item(item)
		_hud.show_item_toast(item, true)
		_start_floor()
		return
	_inventory.add_item(item)
	_hud.show_item_toast(item)
	if not _pending_duplicate.is_empty():
		# Duplicador: the next pick chooses which owned item counts twice.
		_choosing_duplicate = true
		_hud.show_banner("Duplicador: elige objeto")
		_item_offer.offer(_pending_duplicate, _player.global_position)
		_pending_duplicate = []
		return
	_start_floor()


func _on_duplicate_requested(choices: Array[ItemData]) -> void:
	_pending_duplicate = choices


func _on_player_died() -> void:
	_is_game_over = true
	_pause_menu.close()
	_pause_menu.enabled = false
	if _map != null:
		_map.cancel()
	_events.stop()
	_spawner.stop_wave()
	_item_offer.clear()
	_scrap.clear()
	_card_hand.end_floor()
	_hud.show_game_over(GameState.floor_number)
