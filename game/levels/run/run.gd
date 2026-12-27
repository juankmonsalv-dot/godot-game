extends "res://levels/run/run_floor_end.gd"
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
##
## The script is split by floor phase: run_state.gd (exports and state),
## run_floor_start.gd (start of a floor, node types), run_floor_end.gd (wave
## end, rewards, item offer) and this file (setup, input, game over).


func _ready() -> void:
	_rng.randomize()
	_add_echo()
	_start_stage = _pick_start_stage()
	if not Game.is_test_mode:  # there the debug panel sets it
		DifficultyModifiers.threat_level = ThreatLevels.playable(get_node_or_null(^"/root/Profile"),
				Game.selected_ship, Game.threat_level, _start_stage)
	_lock_items()
	_build_card_pool(Game.selected_ship)
	GameState.reset(StageKeyCatalog.first_floor_of_stage(floors, _start_stage) if _start_stage > 1 else 1)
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
	_apply_ship(Game.selected_ship)
	_grant_start_bonus()
	_start_floor()


func _exit_tree() -> void:
	if not Game.is_test_mode:
		DifficultyModifiers.threat_level = 0
	if item_pool != null:
		item_pool.locked_ids = {}
	if _decisions != null and _decisions.pool != null:
		_decisions.pool.locked_ids = {}


## El Eco: a build that won an earlier run can be the boss of a floor.
func _add_echo() -> void:
	var director := EchoDirector.new()
	director.name = "EchoDirector"
	add_child(director)
	director.setup(get_node_or_null(^"RunTracker") as RunTracker, _player, _inventory, _spawner, _item_offer, _rng)
	floors = director.add_to_floors(floors)


## Items the profile has not unlocked stay out of every offer (wave, boss,
## shop, events...). Test mode plays with every item.
func _lock_items() -> void:
	if item_pool == null:
		return
	var profile: Node = get_node_or_null(^"/root/Profile")
	if Game.is_test_mode or profile == null:
		item_pool.locked_ids = {}
	else:
		item_pool.locked_ids = profile.get_locked_ids("item:")
	if _decisions != null and _decisions.pool != null:
		var all_open: bool = Game.is_test_mode or profile == null
		_decisions.pool.locked_ids = {} if all_open else profile.get_locked_ids("event:")


## The run's own reward pool: the shared one plus the ship's signature cards,
## minus the cards the profile has not unlocked ("card:"; test mode = all).
## Shop and decisions use it too. The shared resource is never changed.
func _build_card_pool(ship: ShipData) -> void:
	if reward_pool == null:
		return
	var profile: Node = get_node_or_null(^"/root/Profile")
	var locked: Dictionary = {}
	if not Game.is_test_mode and profile != null:
		locked = profile.get_locked_ids("card:")
	var cards: Array[CardData] = reward_pool.cards.duplicate()
	if ship != null:
		cards.append_array(ship.signature_cards)
	var pool := CardPool.new()
	for card: CardData in cards:
		if card != null and not locked.has(card.id) and not pool.cards.has(card):
			pool.cards.append(card)
	reward_pool = pool
	if _decisions != null:
		_decisions.card_pool = pool
	var shop: Node = get_node_or_null(^"Shop")
	if shop != null:
		shop.set(&"card_pool", pool)


## Game.start_stage if the profile has opened it, else 1.
func _pick_start_stage() -> int:
	var stage: int = Game.start_stage
	if stage <= 1 or stage_keys == null:
		return 1
	if not stage_keys.is_stage_open(get_node_or_null(^"/root/Profile"), stage):
		return 1
	return stage


## Starting on a later stage: items, cards and money for the stages skipped.
func _grant_start_bonus() -> void:
	var skipped: int = _start_stage - 1
	if skipped <= 0:
		return
	GameState.add_loot(start_money_per_stage * skipped, 0)
	if reward_pool != null:
		var progress: float = CardPool.progress_for_floor(GameState.floor_number)
		for card: CardData in reward_pool.pick_random(start_cards_per_stage * skipped, _rng, progress):
			_card_hand.add_card_to_collection(card)
	if item_pool != null:
		for item: ItemData in item_pool.pick_random(start_items_per_stage * skipped, _rng,
				_inventory.get_owned_ids(), ItemData.Rarity.FILLER, _start_stage):
			_inventory.add_item(item)


## The ship picked on the selection screen: stats, weapon, deck and ability
## (ShipLoadout), with its talent tree. Without one the Player scene plays as it is.
func _apply_ship(ship: ShipData) -> void:
	var talents: Array[TalentNode] = []
	if ship != null:
		# Talent tree nodes bought on the profile (meta progression).
		talents = ShipTalents.get_owned(get_node_or_null(^"/root/Profile"), ship)
		ship = ShipTalents.apply_to_ship(ship, talents)
		var money: int = ShipTalents.get_start_money(talents)
		if money > 0:
			GameState.add_loot(money, 0)
	var controller: ShipAbilityController = ShipLoadout.apply(ship, _player, _card_hand,
			_inventory, _spawner)
	ShipTalents.attach_effects(talents, _inventory)
	if controller != null:
		var indicator := AbilityIndicator.new()
		_hud.add_ability_indicator(indicator)
		indicator.bind(controller)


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
	if not _is_game_over or _key_screen != null or _summary_screen != null:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Game.change_screen("main_menu")



func _on_player_died() -> void:
	_stop_run()
	_show_summary(RunSummary.Reason.DEATH)
