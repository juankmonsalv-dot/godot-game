extends "res://levels/run/run_floor_start.gd"
## Run, part 3 of 4: during and after the wave. Rewards (card, money, minerals),
## a first boss kill that drops a stage key (shown, the run goes on), the end-of-run summary,
## the item offer (boss, elite and event bonuses, Duplicador) and the pick that
## starts the next floor.


## Rarity weights of the items the Forja estelar makes: filler and upgrade.
static var forge_weights: PackedFloat32Array = PackedFloat32Array([65.0, 35.0, 0.0, 0.0])


func _on_wave_started(wave: WaveData) -> void:
	_hud.hide_banner()
	var theme: EnemyTheme = _spawner.current_theme
	if theme != null and not wave.has_boss():
		var text: String = "Flota: %s" % theme.display_name
		_hud.show_banner(text)
		await get_tree().create_timer(2.5).timeout
		if _hud.get_banner_text() == text:
			_hud.hide_banner()


func _on_wave_cleared(_wave: WaveData) -> void:
	if _is_game_over:
		return
	_player.cruise_enabled = true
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
	if _beat_boss and _try_finish_with_victory(_get_floor_wave().stage):
		return
	if _beat_boss and _try_award_key(_get_floor_wave().stage):
		return  # first kill of this boss: the key screen resumes the floor's end
	_reward_floor()


## Loot of a cleared floor: money, minerals and the card reward screen.
func _reward_floor() -> void:
	var floor_number: int = GameState.floor_number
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
	if _inventory.forged_items > 0:
		_grant_forged_items(owned)
		owned = _inventory.get_owned_ids()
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
	var count: int = items_per_offer + _inventory.offer_bonus_items + (1 if _beat_boss else 0) - choices.size()
	if _event_reward != null:
		count += _event_reward.bonus_items
	choices.append_array(item_pool.pick_random(maxi(0, count), _rng, owned, ItemData.Rarity.FILLER,
			stage, _legendaries_left(choices)))
	_event_reward = null
	if _beat_boss and _secret != null:
		choices = _secret.add_to_boss_offer(choices, _get_beaten_stage())
	if choices.is_empty():
		return false
	_item_offer.offer(choices, _player.global_position,
			"Jefe derrotado: elige un objeto" if _beat_boss else "Oleada superada: elige un objeto")
	return true


## Stage of the floor just cleared (the floor number already advanced).
func _get_beaten_stage() -> int:
	return floors[(GameState.floor_number - 2 + floors.size()) % floors.size()].stage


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


## Forja estelar: free filler/upgrade items. They wait for the end of the floor
## because stat items must not be applied on top of card buffs.
func _grant_forged_items(owned: Array[StringName]) -> void:
	for item: ItemData in item_pool.pick_weighted(_inventory.forged_items, _rng, forge_weights, owned, 0, 0):
		_inventory.add_item(item)
		_hud.show_item_toast(item)
	_inventory.forged_items = 0


func _on_event_finished(_event_data: EventData, success: bool) -> void:
	_event_succeeded = success


func _on_enemy_died(_enemy_data: EnemyData, death_position: Vector2, killed_by_player: bool) -> void:
	if killed_by_player:
		_scrap.drop_from_kill(death_position)


func _on_item_chosen(item: ItemData) -> void:
	if _secret != null and _secret.take_choice(item):
		_start_floor()
		return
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
		_item_offer.offer(_pending_duplicate, _player.global_position, "Duplicador: elige el objeto que cuenta doble")
		_pending_duplicate = []
		return
	_start_floor()


func _on_duplicate_requested(choices: Array[ItemData]) -> void:
	_pending_duplicate = choices


## First kill of a stage's boss: its key is saved (next stage opened for later
## runs) and shown over the paused arena; Enter closes it and the run goes on
## with the floor's rewards. Returns false when the boss drops no key or the
## profile already has it.
func _try_award_key(stage: int) -> bool:
	if stage_keys == null or _is_game_over:
		return false
	var profile: Node = get_node_or_null(^"/root/Profile")
	var key: StageKeyData = stage_keys.key_to_award(profile, stage)
	if key == null or profile == null:
		return false
	stage_keys.award(profile, key)
	_hud.hide_banner()
	get_tree().paused = true
	_pause_menu.enabled = false
	var boss: BossData = _get_floor_wave().boss
	_key_screen = KeyFoundScreen.new()
	add_child(_key_screen)
	_key_screen.closed.connect(_on_key_screen_closed)
	_key_screen.show_key(key, boss.display_name if boss != null else "Jefe")
	return true


func _on_key_screen_closed() -> void:
	_key_screen.queue_free()
	_key_screen = null
	get_tree().paused = false
	if _is_game_over:
		return
	_pause_menu.enabled = true
	_reward_floor()


## The last stage's boss fell: the win is saved and the pilot picks a portal,
## home or endless floors (without portals, straight home).
func _try_finish_with_victory(stage: int) -> bool:
	if _endless != null:
		return false  # already won: endless bosses open no rift and end nothing
	if _try_open_rift(stage):
		return false
	if _try_show_origin_ending(stage):
		return true
	if not end_on_final_boss or _is_game_over or stage < _last_stage():
		return false
	var tracker: RunTracker = get_node_or_null(^"RunTracker") as RunTracker
	if tracker != null:
		tracker.record_win()
	if _route == null or RunMap.auto_pick:
		_finish_with_victory()
	else:
		_offer_way_home()
	return true


func _offer_way_home() -> void:
	var plan := EndlessRun.new(GameState.floor_number, _rng)
	var profile: Node = get_node_or_null(^"/root/Profile")
	plan.guest_boss = func() -> BossData: return EchoVault.roll_boss(profile, _rng, plan.config.guest_boss_health)
	floors = floors.duplicate()  # the scene's own list stays as it is
	plan.extend(floors, GameState.floor_number + 1)
	_spawner.forced_theme = plan.get_theme(GameState.floor_number + 1)  # the jump shows its place
	var next_stage: int = floors[GameState.floor_number].stage
	var backdrop: PixelBackdrop = get_node_or_null(^"Background") as PixelBackdrop
	if backdrop != null and next_stage != _get_floor_wave().stage:
		backdrop.set_next_stage(next_stage)  # back from the secret stage
	var home := MapNode.new(MapNode.Type.HOME)
	var onward := MapNode.new(MapNode.Type.ENDLESS)
	home.revealed = true
	onward.revealed = true
	var ways: Array[MapNode] = [home, onward]
	var chosen: MapNode = await _route.choose_portal(ways, "¡Victoria guardada! ¿Volver a casa o seguir saltando?")
	if _is_game_over or not is_inside_tree():
		return
	if chosen != onward:
		_finish_with_victory()
		return
	_endless = plan
	if _secret != null:
		_secret.close()
	if _map != null:
		_map.skip_wormhole = true  # this portal was already the way there
	if _map != null and plan.config.map_generator != null:
		_map.generator = plan.config.map_generator
	var tracker: RunTracker = get_node_or_null(^"RunTracker") as RunTracker
	if tracker != null:
		tracker.start_endless(GameState.floor_number)
	_reward_floor()


func _finish_with_victory() -> void:
	_stop_run()
	_hud.hide_banner()
	var tracker: RunTracker = get_node_or_null(^"RunTracker") as RunTracker
	if tracker != null:
		tracker.win_run()
	_show_summary(RunSummary.Reason.VICTORY)


## With the three signal fragments the last boss is not the end: the win is
## counted, the secret stage goes after the last floor and the run goes on.
func _try_open_rift(stage: int) -> bool:
	if _secret == null or _is_game_over or not _secret.is_complete() or _secret.is_rift_open \
			or stage < _last_stage():
		return false
	var tracker: RunTracker = get_node_or_null(^"RunTracker") as RunTracker
	if tracker != null:
		tracker.record_win()
	floors = _secret.open_rift(floors)
	var backdrop: PixelBackdrop = get_node_or_null(^"Background") as PixelBackdrop
	if backdrop != null:
		backdrop.set_next_stage(_secret.get_stage())
	return true


## The true boss fell: its own ending first, then the normal victory.
func _try_show_origin_ending(stage: int) -> bool:
	if _secret == null or _is_game_over or not _secret.is_rift_open or stage != _secret.get_stage() \
			or _origin_ending != null:
		return false
	var tracker: RunTracker = get_node_or_null(^"RunTracker") as RunTracker
	var is_first: bool = tracker != null and tracker.record_true_win()
	_hud.hide_banner()
	get_tree().paused = true
	_pause_menu.enabled = false
	_origin_ending = OriginEnding.new()
	add_child(_origin_ending)
	_origin_ending.closed.connect(_on_origin_ending_closed.bind(stage))
	_origin_ending.play(Game.selected_ship, is_first)
	return true


func _on_origin_ending_closed(stage: int) -> void:
	_origin_ending.hide()
	get_tree().paused = false
	_pause_menu.enabled = true
	if not _is_game_over and not _try_finish_with_victory(stage):
		_reward_floor()


func _last_stage() -> int:
	var last: int = 1
	for wave: WaveData in floors:
		if wave != null:
			last = maxi(last, wave.stage)
	return last


## End-of-run summary over the frozen arena (RunSummaryScreen); Enter goes
## back to the menu. Without a RunTracker, the HUD's plain game over line.
func _show_summary(reason: RunSummary.Reason) -> void:
	var tracker: RunTracker = get_node_or_null(^"RunTracker") as RunTracker
	if tracker == null:
		_hud.show_game_over(GameState.floor_number)
		return
	_summary_screen = RunSummaryScreen.new()
	add_child(_summary_screen)
	_summary_screen.closed.connect(Game.change_screen.bind("main_menu"))
	_summary_screen.restart_requested.connect(Game.change_screen.bind("run"))
	_summary_screen.show_summary(tracker.finish_run(reason))


func _stop_run() -> void:
	_is_game_over = true
	_pause_menu.close()
	_pause_menu.enabled = false
	_touch_controls.enabled = false
	if _map != null:
		_map.cancel()
	_events.stop()
	_spawner.stop_wave()
	_item_offer.clear()
	_scrap.clear()
	_card_hand.end_floor()
