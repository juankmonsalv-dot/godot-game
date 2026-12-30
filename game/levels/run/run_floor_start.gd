extends "res://levels/run/run_state.gd"
## Run, part 2 of 4: start of a floor. Picks the map node and plays it: a wave
## (combat, elite, event, boss) or a node without one (decision, shop,
## workshop, treasure).


func _start_floor() -> void:
	if floors.is_empty():
		push_error("Run: no floors assigned")
		return
	_node = null
	if _endless != null:
		_get_floor_wave()  # the map below needs the whole leg
		_spawner.forced_theme = _endless.get_theme(GameState.floor_number)
		if _endless.is_leg_start(GameState.floor_number):
			await _decisions.run_event(_endless.make_curse_event(GameState.floor_number, _player.max_hp))
			if _is_game_over or not is_inside_tree():
				return
	_spawner.next_wave = _get_floor_wave()  # the portal jump already shows its boss's place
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
	if _route != null:
		_route.leave_tunnel()  # a wave after all: it needs an arena
	# Shops have no enemies: conditions (harder next floor, more loot) wait for a real wave.
	if type != MapNode.Type.SHOP:
		if _map != null:
			wave = _map.modify_wave(_node, wave)
		wave = _decisions.apply_to_wave(wave)
		wave = ThreatLevels.apply_to_wave(wave, GameState.floor_number, elite_affixes)
		if type == MapNode.Type.COMBAT or type == MapNode.Type.BOSS:
			_events.event_chance = clampf(_base_event_chance + _inventory.event_chance_bonus, 0.0, 1.0)
			event = _events.choose_event(wave, GameState.floor_number)
	if _node != null and type != _node.type:
		_node.type = type
	_floor_event = event
	_event_succeeded = false
	_hud.set_elite_floor(type == MapNode.Type.ELITE)
	var title: String = "Etapa %d · Piso %d" % [wave.stage, GameState.floor_number]
	if _endless != null:
		title = "Sin fin · Piso %d · Profundidad %d" % [GameState.floor_number, _endless.get_depth(GameState.floor_number)]
	if DifficultyModifiers.threat_level > 0:
		title = "%s · Amenaza %d" % [title, DifficultyModifiers.threat_level]
	if _node != null and (type == MapNode.Type.ELITE or type == MapNode.Type.SHOP):
		title = "%s\n%s" % [title, _node.get_display_name()]
	if wave.has_boss():
		title = "%s · Jefe: %s" % [title, wave.boss.display_name]
		if wave.partner_boss != null:
			title = "%s + %s" % [title, wave.partner_boss.display_name]
	if event != null and type != MapNode.Type.SHOP:
		title = "%s · %s" % [title, event.display_name]
	_hud.show_banner(title)
	await get_tree().create_timer(floor_start_delay).timeout
	if _is_game_over:
		return
	if type != MapNode.Type.SHOP:
		_card_hand.start_floor()
		_player.cruise_enabled = false
		if _route != null:
			_route.restore_arena()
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


## Workshop node: the game pauses while the player pays for a few services, or leaves.
func _run_workshop() -> void:
	if workshop == null:
		return
	if _workshop_screen == null:
		_workshop_screen = WorkshopScreen.new()
		_workshop_screen.name = "WorkshopScreen"
		add_child(_workshop_screen)
	var was_paused: bool = get_tree().paused
	get_tree().paused = true
	var price_multiplier: float = _inventory.shop_price_multiplier * ThreatLevels.price_multiplier()
	_workshop_screen.open(workshop, _player, _card_hand, price_multiplier)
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
	_item_offer.offer(choices, _player.global_position, "Tesoro: toma el objeto" if choices.size() == 1
			else "Tesoro: elige un objeto gratis")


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
