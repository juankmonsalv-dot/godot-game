class_name DebugRunTools
extends RefCounted
## What the debug panel does to the running scene. Every function finds the
## pieces it needs (Player, WaveSpawner, EventDirector...) in the current
## scene and returns a status text in Spanish. Missing pieces are not an
## error: the function says what is missing, so the panel works on top of
## any test scene, not only the run.
##
## Nothing in the game knows about this file. The run's flow is driven from
## here through its public pieces; the few private run members used are
## looked up by name (has_method/get) and fail with a message, not a crash.

## Damage to kill everything at once.
const KILL_DAMAGE: int = 10_000_000
## Enemies appear this far from the ship.
const SPAWN_DISTANCE_MIN: float = 260.0
const SPAWN_DISTANCE_MAX: float = 420.0

var tree: SceneTree
## When on, a floor does not end when every enemy is dead (Pasar oleada still
## ends it). The panel re-applies it every frame: the director resets it.
var hold_floor: bool = false
var invincible: bool = false:
	set(value):
		invincible = value
		_apply_invincible()

var _rng := RandomNumberGenerator.new()
var _scene_id: int = 0
var _pieces: Dictionary = {}  # class name -> Node
var _guarded_player: Player
var _guard: Callable = _block_damage


func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree
	_rng.randomize()


## The piece of the current scene with that class (or its subclass), or null.
## Cached per scene; pass a class name, e.g. &"WaveSpawner".
func find_piece(class_name_: StringName) -> Node:
	var scene: Node = tree.current_scene
	if scene == null:
		return null
	if scene.get_instance_id() != _scene_id:
		_scene_id = scene.get_instance_id()
		_pieces.clear()
	var cached: Node = _pieces.get(class_name_) as Node
	if is_instance_valid(cached) and cached.is_inside_tree():
		return cached
	var found: Node = _search(scene, class_name_)
	_pieces[class_name_] = found
	return found


func get_player() -> Player:
	return find_piece(&"Player") as Player


func get_spawner() -> WaveSpawner:
	return find_piece(&"WaveSpawner") as WaveSpawner


func get_events() -> EventDirector:
	return find_piece(&"EventDirector") as EventDirector


func get_card_hand() -> CardHand:
	return find_piece(&"CardHand") as CardHand


func get_inventory() -> ItemInventory:
	return find_piece(&"ItemInventory") as ItemInventory


## Called every frame by the panel.
func update() -> void:
	if hold_floor:
		var spawner: WaveSpawner = get_spawner()
		if spawner != null and spawner.is_running:
			spawner.hold_clear = true
	if invincible and get_player() != _guarded_player:
		_apply_invincible()  # New scene, new ship.


## Leaves the scene as it found it (speed, hitboxes, damage filter).
func cleanup() -> void:
	invincible = false
	hold_floor = false


# --- Ship -------------------------------------------------------------------

func heal_full() -> String:
	var player: Player = get_player()
	if player == null:
		return "No hay nave en esta escena"
	player.heal(player.max_hp)
	return "Casco reparado (%d/%d)" % [player.hp, player.max_hp]


func add_max_hp(amount: int) -> String:
	var player: Player = get_player()
	if player == null:
		return "No hay nave en esta escena"
	player.max_hp += amount
	player.heal(amount)
	return "Casco máximo %d" % player.max_hp


func kill_player() -> String:
	var player: Player = get_player()
	if player == null:
		return "No hay nave en esta escena"
	invincible = false
	player.kill()
	return "Nave destruida"


func fill_energy() -> String:
	var hand: CardHand = get_card_hand()
	if hand == null:
		return "No hay mano de cartas en esta escena"
	hand.add_energy(hand.max_energy)
	return "Energía llena (%d)" % int(hand.max_energy)


func give_card(card: CardData, to_hand: bool) -> String:
	var hand: CardHand = get_card_hand()
	if hand == null:
		return "No hay mano de cartas en esta escena"
	hand.add_card_to_collection(card)
	if to_hand and not hand.hand.is_empty():
		hand.set_slot_card(0, card)
		return "%s en la mano (Q) y en el mazo" % DebugCatalog.get_label(card)
	return "%s añadida al mazo" % DebugCatalog.get_label(card)


func add_gold(amount: int) -> String:
	var game_state: Node = _get_game_state()
	if game_state == null:
		return "No hay GameState"
	game_state.call(&"add_loot", amount, 0)
	return "+%d oro (total %d)" % [amount, game_state.get(&"money")]


# --- Items ------------------------------------------------------------------

## Permanent currency (Núcleos) in the profile.
func add_cores(amount: int) -> String:
	var profile: Node = tree.root.get_node_or_null(^"Profile")
	if profile == null:
		return "No hay perfil"
	profile.call(&"add_cores", amount)
	profile.call(&"save_profile")
	return "+%d Núcleos (%d)" % [amount, int(profile.call(&"get_cores"))]


## Opens every unlock any milestone gives and every boss key / stage, without
## granting the milestones themselves (their challenges can still be tested).
func unlock_all() -> String:
	var profile: Node = tree.root.get_node_or_null(^"Profile")
	if profile == null:
		return "No hay perfil"
	var count: int = 0
	var catalog: MilestoneCatalog = profile.get(&"catalog") as MilestoneCatalog
	if catalog != null:
		for milestone: MilestoneData in catalog.milestones:
			for unlock_id: String in milestone.unlocks if milestone != null else PackedStringArray():
				if not profile.call(&"is_unlocked", unlock_id):
					profile.call(&"unlock", unlock_id)
					count += 1
	var keys: StageKeyCatalog = load("res://data/meta/stage_keys.tres") as StageKeyCatalog
	if keys != null:
		for key: StageKeyData in keys.keys:
			if keys.key_to_award(profile, key.boss_stage) != null:
				keys.award(profile, key)
				count += 1
	if not profile.call(&"is_unlocked", ThreatLevels.ALL_OPEN):
		profile.call(&"unlock", ThreatLevels.ALL_OPEN)
		count += 1
	profile.call(&"save_profile")
	return "Desbloqueado todo (%d nuevos)" % count


func give_item(item: ItemData) -> String:
	var inventory: ItemInventory = get_inventory()
	if inventory == null:
		return "No hay inventario de objetos en esta escena"
	var owned: bool = inventory.has_item(item.id)
	inventory.add_item(item)
	_toast_item(item)
	return "%s %s" % ["Otra copia de" if owned else "Objeto:", DebugCatalog.get_label(item)]


func give_random_items(items: Array[Resource], count: int) -> String:
	var inventory: ItemInventory = get_inventory()
	if inventory == null:
		return "No hay inventario de objetos en esta escena"
	var left: Array[Resource] = []
	for item: Resource in items:
		if not inventory.has_item((item as ItemData).id):
			left.append(item)
	left.shuffle()
	var names: PackedStringArray = PackedStringArray()
	for i: int in mini(count, left.size()):
		var item: ItemData = left[i] as ItemData
		inventory.add_item(item)
		_toast_item(item)
		names.append(DebugCatalog.get_label(item))
	if names.is_empty():
		return "Ya tienes todos los objetos"
	return "Objetos: %s" % ", ".join(names)


func owns_item(item: ItemData) -> bool:
	var inventory: ItemInventory = get_inventory()
	return inventory != null and inventory.has_item(item.id)


# --- Waves and floors ---------------------------------------------------------

## Ends the current wave as if it were cleared (the reward follows as usual).
func skip_wave() -> String:
	var spawner: WaveSpawner = get_spawner()
	if spawner == null:
		return "No hay WaveSpawner en esta escena"
	if not spawner.is_running:
		return "No hay oleada en curso"
	spawner.finish_wave()
	return "Oleada terminada"


func kill_all_enemies() -> String:
	var spawner: WaveSpawner = get_spawner()
	if spawner == null:
		return "No hay WaveSpawner en esta escena"
	if not spawner.is_running:
		return "No hay oleada en curso"
	var count: int = spawner.get_active_enemies().size()
	spawner.damage_all_enemies(KILL_DAMAGE)
	return "%d enemigos destruidos" % count


func clear_enemy_bullets() -> String:
	var spawner: WaveSpawner = get_spawner()
	if spawner == null:
		return "No hay WaveSpawner en esta escena"
	spawner.get_projectile_pool().clear()
	return "Balas enemigas borradas"


## Drops the current floor (no reward) and plays `wave` right now, with
## `event` or none. The run goes on from there as usual: when it is cleared
## the reward and items of the current floor number follow.
func play_wave(wave: WaveData, event: EventData = null) -> String:
	if wave == null:
		return "No hay oleada"
	var spawner: WaveSpawner = get_spawner()
	var player: Player = get_player()
	if spawner == null or player == null:
		return "Hace falta una escena con nave y WaveSpawner"
	_drop_floor()
	var director: EventDirector = get_events()
	if director != null and director.context.spawner != null:
		director.start_floor(wave, event)
	else:
		if event != null:
			return "No hay EventDirector en esta escena"
		spawner.start_wave(wave, player)
	_hide_banner()
	var text: String = "Oleada: %s" % DebugCatalog.get_label(wave)
	return text + (" · evento %s" % event.display_name if event != null else "")


## A wave with no squads that never ends on its own: spawn what you want
## (Enemigos tab), then Pasar oleada for the reward. Keeps the floor's
## health, speed and damage multipliers.
func empty_arena() -> String:
	var spawner: WaveSpawner = get_spawner()
	var player: Player = get_player()
	if spawner == null or player == null:
		return "Hace falta una escena con nave y WaveSpawner"
	_drop_floor()
	spawner.hold_clear = true
	spawner.start_wave(_make_empty_wave(), player, WaveSpawner.TimelineMode.NONE)
	_hide_banner()
	return "Arena vacía: genera enemigos y usa Pasar oleada para terminar"


## The run's theme for its stage from the next floor on (its enemies and its boss).
func use_theme(theme: EnemyTheme) -> String:
	var run: Node = tree.current_scene
	var spawner: WaveSpawner = get_spawner()
	if spawner == null or run == null or not run.has_method(&"_start_floor"):
		return "Cambiar la temática solo funciona en la partida (run.tscn)"
	spawner.set_stage_theme(theme)
	run.set(&"_boss_floor", -1)  # its boss is drawn again
	return "Etapa %d: %s desde el próximo piso" % [theme.stage, theme.display_name]


## The floor's boss fight alone (floor multipliers kept), right now.
func fight_boss(boss: BossData) -> String:
	var wave: WaveData = _make_empty_wave()
	wave.boss = boss
	wave.boss_start_time = 0.0
	var text: String = play_wave(wave)
	return text if not text.begins_with("Oleada") else "Jefe: %s" % boss.display_name


func spawn_enemies(enemy: EnemyData, count: int) -> String:
	var spawner: WaveSpawner = _ensure_wave()
	if spawner == null:
		return "Hace falta una escena con nave y WaveSpawner"
	var center: Vector2 = get_player().global_position
	for i: int in count:
		var offset: Vector2 = Vector2.from_angle(_rng.randf() * TAU) \
				* _rng.randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
		spawner.spawn_enemy_at(enemy, center + offset)
	return "%d × %s" % [count, DebugCatalog.get_label(enemy)]


func spawn_squads(squad: SquadData, count: int) -> String:
	var spawner: WaveSpawner = _ensure_wave()
	if spawner == null:
		return "Hace falta una escena con nave y WaveSpawner"
	for i: int in count:
		spawner.spawn_squad(squad)
	return "%d × escuadrón %s (%d naves)" % [count, DebugCatalog.get_label(squad), squad.get_size() * count]


## Starts floor `floor_number` from its banner, as if the ship had just
## arrived (decision events, random events and all). Needs the run scene.
func go_to_floor(floor_number: int) -> String:
	var run: Node = tree.current_scene
	if run == null or not run.has_method(&"_start_floor"):
		return "Saltar de piso solo funciona en la partida (run.tscn)"
	var game_state: Node = _get_game_state()
	if game_state == null:
		return "No hay GameState"
	_drop_floor()
	floor_number = maxi(1, floor_number)
	game_state.set(&"floor_number", floor_number)
	game_state.emit_signal(&"floor_changed", floor_number)
	run.call(&"_start_floor")
	return "Piso %d" % floor_number


## Straight to the last boss with the three signal fragments: beating it opens
## the secret stage.
func open_rift() -> String:
	var secret: SecretSignal = find_piece(&"SecretSignal") as SecretSignal
	if secret == null:
		return "La grieta solo existe en la partida (run.tscn)"
	if secret.is_rift_open:
		return "La grieta ya está abierta"
	while not secret.is_complete():
		secret.add_fragment()
	go_to_floor(get_run_floors().size())
	return "Señal completa: vence a este jefe y se abre la grieta"


func get_floor_number() -> int:
	var game_state: Node = _get_game_state()
	return int(game_state.get(&"floor_number")) if game_state != null else 1


## The run's floor list (WaveData per floor), empty outside the run.
func get_run_floors() -> Array[WaveData]:
	var floors: Array[WaveData] = []
	var run: Node = tree.current_scene
	var list: Variant = run.get(&"floors") if run != null else null
	if list is Array:
		for wave: Variant in list:
			if wave is WaveData:
				floors.append(wave)
	return floors


# --- Events -------------------------------------------------------------------

## Plays the current floor's wave again with this event, right now.
func start_event_now(event: EventData) -> String:
	var spawner: WaveSpawner = get_spawner()
	var wave: WaveData = spawner.current_wave if spawner != null else null
	if wave == null:
		var floors: Array[WaveData] = get_run_floors()
		if not floors.is_empty():
			wave = floors[(get_floor_number() - 1) % floors.size()]
	if wave == null:
		return "No hay oleada para el evento"
	return play_wave(wave, event)


## Every floor gets `event` from now on (null = back to random).
func force_event(event: EventData) -> String:
	var director: EventDirector = get_events()
	if director == null:
		return "No hay EventDirector en esta escena"
	director.forced_event = event
	return "Evento fijo: %s" % event.display_name if event != null else "Eventos al azar otra vez"


func get_forced_event() -> EventData:
	var director: EventDirector = get_events()
	return director.forced_event if director != null else null


## The decision director (PR #41) if this scene has one. Untyped on purpose:
## the panel must compile before and after that class exists.
func get_decisions() -> Node:
	return find_piece(&"DecisionDirector")


## Opens the decision screen with `decision` now (the game pauses while it is open).
func show_decision_now(decision: Resource) -> String:
	var director: Node = get_decisions()
	if director == null or not director.has_method(&"run_before_floor"):
		return "No hay DecisionDirector en esta escena"
	var previous: Variant = director.get(&"forced_event")
	director.set(&"forced_event", decision)
	_show_decision(director, previous)
	return "Decisión: %s" % DebugCatalog.get_label(decision)


## Every floor from 2 on opens with `decision` (null = back to random).
func force_decision(decision: Resource) -> String:
	var director: Node = get_decisions()
	if director == null:
		return "No hay DecisionDirector en esta escena"
	director.set(&"forced_event", decision)
	if decision == null:
		return "Decisiones al azar otra vez"
	return "Decisión fija: %s" % DebugCatalog.get_label(decision)


# --- Internals ----------------------------------------------------------------

func _show_decision(director: Node, previous: Variant) -> void:
	# The director refuses floor 1; ask for floor 2 at least.
	await director.call(&"run_before_floor", maxi(2, get_floor_number()))
	if is_instance_valid(director):
		director.set(&"forced_event", previous)


## Stops whatever the floor is doing: event, wave, reward, item offer, scrap.
func _drop_floor() -> void:
	tree.paused = false
	var director: EventDirector = get_events()
	if director != null:
		director.stop()
	var spawner: WaveSpawner = get_spawner()
	if spawner != null:
		spawner.hold_clear = false
		spawner.stop_wave()
	var reward: Node = find_piece(&"RewardScreen")
	if reward != null and reward.has_method(&"hide"):
		reward.call(&"hide")
	var offer: ItemOffer = find_piece(&"ItemOffer") as ItemOffer
	if offer != null:
		offer.clear()
	var scrap: ScrapField = find_piece(&"ScrapField") as ScrapField
	if scrap != null:
		scrap.clear()
	var hand: CardHand = get_card_hand()
	if hand != null:
		hand.end_floor()
		hand.start_floor()
	var run: Node = tree.current_scene
	if run != null and &"_floor_event" in run:
		run.set(&"_floor_event", null)
		run.set(&"_event_reward", null)


## The running wave, or an empty arena started for it.
func _ensure_wave() -> WaveSpawner:
	var spawner: WaveSpawner = get_spawner()
	if spawner == null or get_player() == null:
		return null
	if not spawner.is_running:
		empty_arena()
	return spawner


func _make_empty_wave() -> WaveData:
	var spawner: WaveSpawner = get_spawner()
	var base: WaveData = spawner.current_wave if spawner != null else null
	if base == null:
		var floors: Array[WaveData] = get_run_floors()
		if not floors.is_empty():
			base = floors[(get_floor_number() - 1) % floors.size()]
	var wave: WaveData = base.duplicate() as WaveData if base != null else WaveData.new()
	wave.display_name = "Arena de pruebas"
	wave.spawns = []
	wave.boss = null
	wave.event = null
	return wave


func _hide_banner() -> void:
	var hud: Node = find_piece(&"RunHud")
	if hud != null and hud.has_method(&"hide_banner"):
		hud.call(&"hide_banner")


func _toast_item(item: ItemData) -> void:
	var hud: Node = find_piece(&"RunHud")
	if hud != null and hud.has_method(&"show_item_toast"):
		hud.call(&"show_item_toast", item)


func _apply_invincible() -> void:
	if is_instance_valid(_guarded_player):
		_guarded_player.damage_filters.erase(_guard)
	_guarded_player = null
	if not invincible:
		return
	_guarded_player = get_player()
	if _guarded_player != null:
		# First in line, so shields and other filters are not spent.
		_guarded_player.damage_filters.push_front(_guard)


func _block_damage(_amount: int) -> int:
	return 0


func _get_game_state() -> Node:
	return tree.root.get_node_or_null(^"GameState")


func _search(node: Node, class_name_: StringName) -> Node:
	var script: Script = node.get_script() as Script
	while script != null:
		if script.get_global_name() == class_name_:
			return node
		script = script.get_base_script()
	for child: Node in node.get_children():
		# Enemies and bullets are many and never hold a piece.
		if child is Enemy:
			continue
		var found: Node = _search(child, class_name_)
		if found != null:
			return found
	return null
