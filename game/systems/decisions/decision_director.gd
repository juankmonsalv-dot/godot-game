class_name DecisionDirector
extends Node
## Narrative decision events between floors (Slay the Spire "?" style). The run
## calls, per floor:
##   await run_before_floor(floor_number)   before the floor's banner: may show
##                                          an event and waits for the player
##   apply_to_wave(wave) -> WaveData        the floor's wave with the active
##                                          conditions applied (a copy if any)
##   end_floor(reward) -> EventReward       on wave_cleared: adds the conditions'
##                                          loot to the event reward, counts down
## Choices pay costs, roll an outcome and apply it: money, hull, cards, items
## and RunConditions (curses, blessings, next floors harder or richer).
## resolve() does all of it without the screen, for tests.
## Cursed items (ItemData.curses) add their conditions when the inventory gets
## them. Their rules run here too: a time limit per floor with reinforcements,
## tougher bosses that drop items, max hull lost every few floors.

signal conditions_changed(conditions: Array[RunCondition])
signal decision_started(event: DecisionEventData)
signal decision_resolved(event: DecisionEventData, choice: DecisionChoice, outcome: DecisionOutcome)
## Time limit of the floor (RunCondition.time_limit): whole seconds left, every
## second while it runs. -1 = no limit this floor.
signal time_left_changed(seconds: int)
## The time limit ran out: `squads` reinforcement squads were sent.
signal time_ran_out(squads: int)
## A condition hit the player after a floor or a boss (hull lost, item won).
signal condition_triggered(condition: RunCondition, text: String)

@export var pool: DecisionPool
## Chance that a floor (from each event's min_floor on) starts with a decision.
@export_range(0.0, 1.0) var chance: float = 0.3
## Every floor from 2 on gets this event (testing).
@export var forced_event: DecisionEventData
## Optional: without it run_before_floor() does nothing (tests use resolve()).
@export var screen: DecisionScreen

@export_group("Run pieces")
@export var player: Player
@export var card_hand: CardHand
@export var inventory: ItemInventory
@export var spawner: WaveSpawner
@export var item_pool: ItemPool
@export var card_pool: CardPool
## RunHud (typed loosely: scripts run by tests compile before the autoloads exist).
@export var hud: CanvasLayer

const BANNER_TIME: float = 2.5

var rng := RandomNumberGenerator.new()
## Active conditions with the floors they have left (0 = rest of the run).
var conditions: Array[RunCondition] = []
var floors_left: PackedInt32Array = PackedInt32Array()
## Floors each active condition has already lasted (-1 = gained during the
## floor being played: it starts counting with the next one).
var floors_active: PackedInt32Array = PackedInt32Array()
var seen_ids: Array[StringName] = []
## Money when there is no GameState (sandbox scenes run on their own).
var local_money: int = 0

var _added_squad_chance: float = 0.0
## Between apply_to_wave() and end_floor().
var _floor_running: bool = false
## Time limit of the floor being played (seconds; < 0 = none).
var _time_left: float = -1.0
var _time_ran_out: bool = false
var _shown_seconds: int = -1
## Ecos del abismo: the next decision event must offer a curse.
var _curse_option_next: bool = false

const GROUP: StringName = &"decision_director"


func _ready() -> void:
	add_to_group(GROUP)
	rng.randomize()
	set_process(false)
	if inventory != null:
		inventory.item_added.connect(_on_item_added)
	if spawner != null:
		spawner.wave_started.connect(_on_wave_started)
		spawner.wave_cleared.connect(_on_wave_cleared)
		spawner.boss_spawned.connect(_on_boss_spawned)
		spawner.boss_defeated.connect(_on_boss_defeated)


func _process(delta: float) -> void:
	if _time_left < 0.0 or _time_ran_out:
		set_process(false)
		return
	if spawner != null and not spawner.is_running:
		return
	_time_left = maxf(0.0, _time_left - delta)
	var seconds: int = ceili(_time_left)
	if seconds != _shown_seconds:
		_shown_seconds = seconds
		time_left_changed.emit(seconds)
	if _time_left <= 0.0:
		_run_out_of_time()


## Maybe shows a decision event before `floor_number` and waits until the
## player closes it. Returns at once when there is none.
## `always` = the run map's decision node: skips the chance roll (the event
## still has to fit the floor and not repeat). Returns true if one was shown.
func run_before_floor(floor_number: int, always: bool = false) -> bool:
	var event: DecisionEventData = choose_event(floor_number, always)
	if event == null or screen == null:
		return false
	seen_ids.append(event.id)
	await run_event(event)
	return true


## Shows one event, whatever the floor, and waits until the player closes it.
func run_event(event: DecisionEventData) -> void:
	if event == null or screen == null:
		return
	decision_started.emit(event)
	var tree: SceneTree = get_tree()
	var was_paused: bool = tree.paused
	tree.paused = true
	screen.open(event, get_money(), player.max_hp if player != null else 99)
	var index: int = await screen.choice_made
	screen.show_result(resolve(event, index))
	await screen.closed
	tree.paused = was_paused


func choose_event(floor_number: int, always: bool = false) -> DecisionEventData:
	if floor_number < 2:
		return null
	if forced_event != null:
		return forced_event
	if pool == null or (not always and rng.randf() >= chance):
		return null
	if _curse_option_next:
		_curse_option_next = false
		var cursed: DecisionEventData = pool.pick(floor_number, rng, seen_ids, true)
		if cursed != null:
			return cursed
	return pool.pick(floor_number, rng, seen_ids)


## Ecos del abismo (RunMap calls it through the group): the next decision
## event is one with a curse among its choices, when one is left.
func require_curse_option() -> void:
	_curse_option_next = true


## Pays the choice, rolls its outcome and applies it. Returns the result text
## (the outcome's text plus one line per change).
func resolve(event: DecisionEventData, choice_index: int) -> String:
	if event == null or choice_index < 0 or choice_index >= event.choices.size():
		return ""
	var choice: DecisionChoice = event.choices[choice_index]
	var lines: PackedStringArray = PackedStringArray()
	if choice.money_cost > 0:
		add_money(-choice.money_cost)
		lines.append("−%d de dinero" % choice.money_cost)
	if choice.max_hull_cost > 0 and player != null:
		player.max_hp -= choice.max_hull_cost
		lines.append("−%d de casco máximo" % choice.max_hull_cost)
	var outcome: DecisionOutcome = choice.pick_outcome(rng)
	var text: String = ""
	if outcome != null:
		text = outcome.text
		lines.append_array(_apply_outcome(outcome))
	decision_resolved.emit(event, choice, outcome)
	if lines.is_empty():
		return text
	return "%s\n\n%s" % [text, "\n".join(lines)] if text != "" else "\n".join(lines)


## The wave of the floor with the active conditions applied. Returns the same
## wave when no condition changes it. Also adds the extra squad chance to the
## spawner until end_floor().
func apply_to_wave(wave: WaveData) -> WaveData:
	_restore_spawner()
	if wave == null:
		return wave
	_floor_running = true
	var squad_chance: float = 0.0
	var result: WaveData = wave
	var forced: EnemyAffix = null
	for i: int in conditions.size():
		var condition: RunCondition = conditions[i]
		squad_chance += condition.extra_squad_chance
		if not condition.changes_wave():
			continue
		if result == wave:
			result = wave.duplicate() as WaveData
		result.enemy_health_multiplier *= condition.enemy_health_multiplier
		result.enemy_damage_multiplier *= condition.enemy_damage_multiplier
		result.enemy_speed_multiplier *= condition.enemy_speed_multiplier
		var bonus: float = condition.affix_chance_bonus + condition.affix_chance_per_floor \
				* float(maxi(0, floors_active[i]) + 1)
		if bonus > 0.0:
			result.affix_chance = minf(1.0, result.affix_chance + bonus)
			if result.affixes.is_empty():
				result.affixes = condition.affixes.duplicate()
		if condition.forced_affix != null:
			forced = condition.forced_affix
	if forced != null:
		var only: Array[EnemyAffix] = [forced]
		result.affixes = only
		result.affix_chance = 1.0
	if spawner != null and squad_chance > 0.0:
		var before: float = spawner.extra_squad_chance
		spawner.extra_squad_chance = minf(1.0, before + squad_chance)
		_added_squad_chance = spawner.extra_squad_chance - before
	return result


## The floor is over: adds the conditions' loot to `reward` (a new one when it
## is null and some condition pays) and counts the conditions down.
## Conditions gained during the floor (a cursed item from the debug panel)
## start counting with the next floor.
func end_floor(reward: EventReward) -> EventReward:
	_restore_spawner()
	_floor_running = false
	var in_time: bool = _time_left >= 0.0 and not _time_ran_out
	_stop_time_limit()
	for i: int in conditions.size():
		var condition: RunCondition = conditions[i]
		if floors_active[i] < 0:
			continue
		var faster: bool = in_time and condition.time_limit > 0.0 \
				and condition.time_limit_reward_multiplier != 1.0
		if not condition.changes_reward() and not faster:
			continue
		if reward == null:
			reward = EventReward.new()
		reward.loot_multiplier *= condition.loot_multiplier
		if faster:
			reward.loot_multiplier *= condition.time_limit_reward_multiplier
			condition_triggered.emit(condition, "%s: ¡a tiempo! Recompensa ×%s" % [
					condition.display_name, _format_number(condition.time_limit_reward_multiplier)])
		reward.bonus_items += condition.bonus_items
		reward.bonus_item_min_rarity = maxi(reward.bonus_item_min_rarity,
				condition.bonus_item_min_rarity) as ItemData.Rarity
	_apply_hull_loss()
	var changed: bool = false
	for i: int in range(conditions.size() - 1, -1, -1):
		if floors_active[i] < 0:
			floors_active[i] = 0
			continue
		floors_active[i] += 1
		if floors_left[i] <= 0:
			continue
		floors_left[i] -= 1
		if floors_left[i] == 0:
			conditions.remove_at(i)
			floors_left.remove_at(i)
			floors_active.remove_at(i)
		changed = true
	if changed:
		conditions_changed.emit(conditions)
	return reward


## Clears every condition (run restarted). Ship and hand changes stay.
func reset() -> void:
	_restore_spawner()
	_stop_time_limit()
	_floor_running = false
	conditions.clear()
	floors_left.clear()
	floors_active.clear()
	seen_ids.clear()
	conditions_changed.emit(conditions)


func add_condition(condition: RunCondition) -> void:
	if condition == null:
		return
	for modifier: StatModifier in condition.ship_modifiers:
		if player != null:
			modifier.apply(player)
	for modifier: StatModifier in condition.hand_modifiers:
		if card_hand != null:
			modifier.apply(card_hand)
	if condition.floors > 0 and condition.is_instant():
		return
	conditions.append(condition)
	floors_left.append(condition.floors)
	floors_active.append(-1 if _floor_running else 0)
	conditions_changed.emit(conditions)


## Seconds left of the floor's time limit (-1 = none).
func get_time_left() -> float:
	return _time_left


## Whether `condition` is the one whose time limit runs this floor.
func is_timing(condition: RunCondition) -> bool:
	return _time_left >= 0.0 and not _time_ran_out and condition.time_limit > 0.0


## What a condition does and how long, e.g. "+30 % de daño enemigo · 1 piso".
## `left` = floors it has left (-1: use its full duration, 0: rest of the run).
static func describe(condition: RunCondition, left: int = -1) -> String:
	if left < 0:
		left = condition.floors
	var duration: String = describe_duration(left)
	var detail: String = condition.description.trim_suffix(".")
	if detail == "":
		return duration
	return "%s%s · %s" % [detail.substr(0, 1).to_lower(), detail.substr(1), duration]


## "1 piso", "3 pisos" or "toda la run" (0 or less).
static func describe_duration(left: int) -> String:
	return "toda la run" if left <= 0 else ("1 piso" if left == 1 else "%d pisos" % left)


## Floors left of the active condition `id`: -1 not active, 0 rest of the run.
func get_floors_left(id: StringName) -> int:
	for i: int in conditions.size():
		if conditions[i].id == id:
			return floors_left[i]
	return -1


func get_money() -> int:
	var state: Node = _get_state()
	return int(state.get(&"money")) if state != null else local_money


func add_money(amount: int) -> void:
	var state: Node = _get_state()
	if state != null:
		state.call(&"add_loot", amount, 0)
	else:
		local_money += amount


func _apply_outcome(outcome: DecisionOutcome) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var money: int = outcome.money + roundi(float(get_money()) * outcome.money_fraction)
	if money != 0:
		add_money(maxi(money, -get_money()))
		lines.append("%s%d de dinero" % ["+" if money > 0 else "−", absi(money)])
	if player != null:
		if outcome.max_hull != 0:
			player.max_hp += outcome.max_hull
			lines.append("%s%d de casco máximo" % ["+" if outcome.max_hull > 0 else "−", absi(outcome.max_hull)])
		if outcome.full_repair:
			player.heal(player.max_hp)
			lines.append("Casco reparado")
		elif outcome.hull > 0:
			player.heal(outcome.hull)
			lines.append("+%d de casco" % outcome.hull)
		elif outcome.hull < 0:
			player.hp = maxi(Balance.HULL_UNIT, player.hp + outcome.hull)
			player.hp_changed.emit(player.hp, player.max_hp)
			lines.append("−%d de casco" % -outcome.hull)
	for card: CardData in _pick_cards(outcome.cards, outcome.card_min_rarity):
		if card_hand != null:
			card_hand.add_card_to_collection(card)
		lines.append("Carta nueva: %s" % card.display_name)
	if outcome.items > 0 and item_pool != null and inventory != null:
		var picked: Array[ItemData] = item_pool.pick_random(outcome.items, rng,
				inventory.get_owned_ids(), outcome.item_min_rarity as ItemData.Rarity)
		if picked.is_empty():
			picked = item_pool.pick_random(outcome.items, rng, inventory.get_owned_ids())
		for item: ItemData in picked:
			inventory.add_item(item)
			if hud != null and hud.has_method(&"show_item_toast"):
				hud.call(&"show_item_toast", item)
			lines.append("Objeto nuevo: %s" % item.display_name)
	for condition: RunCondition in outcome.conditions:
		if condition == null:
			continue
		add_condition(condition)
		var line: String = "%s: %s" % ["Maldición" if condition.is_curse else "Efecto", condition.display_name]
		lines.append("%s (%s)" % [line, describe(condition)])
	return lines


func _pick_cards(count: int, min_rarity: int) -> Array[CardData]:
	var result: Array[CardData] = []
	if count <= 0 or card_pool == null:
		return result
	var filtered := CardPool.new()
	for card: CardData in card_pool.cards:
		if card != null and card.rarity >= min_rarity:
			filtered.cards.append(card)
	if filtered.cards.is_empty():
		filtered = card_pool
	return filtered.pick_random(count, rng)


func _on_item_added(item: ItemData) -> void:
	for condition: RunCondition in item.curses:
		add_condition(condition)


## Starts the floor's time limit: the shortest of the active conditions.
func _on_wave_started(_wave: WaveData) -> void:
	_stop_time_limit()
	var limit: float = 0.0
	for i: int in conditions.size():
		var condition: RunCondition = conditions[i]
		if condition.time_limit > 0.0 and floors_active[i] >= 0:
			limit = condition.time_limit if limit <= 0.0 else minf(limit, condition.time_limit)
	if limit <= 0.0:
		return
	_time_left = limit
	_shown_seconds = ceili(limit)
	time_left_changed.emit(_shown_seconds)
	set_process(true)


func _on_wave_cleared(_wave: WaveData) -> void:
	# end_floor() reads the clock: only stop it, keep whether it ran out.
	set_process(false)


func _stop_time_limit() -> void:
	var was_running: bool = _time_left >= 0.0
	_time_left = -1.0
	_time_ran_out = false
	_shown_seconds = -1
	set_process(false)
	if was_running:
		time_left_changed.emit(-1)


func _run_out_of_time() -> void:
	_time_ran_out = true
	set_process(false)
	var squads: int = 0
	for condition: RunCondition in conditions:
		if condition.time_limit > 0.0:
			squads = maxi(squads, condition.reinforcement_squads)
	var sent: int = 0
	if spawner != null and spawner.is_running and spawner.current_wave != null:
		var choices: Array[SquadData] = []
		for line: WaveSpawn in spawner.current_wave.spawns:
			if line != null:
				choices.append_array(line.get_choices())
		while sent < squads and not choices.is_empty():
			spawner.spawn_squad(spawner.fit_theme(choices[rng.randi() % choices.size()]))
			sent += 1
	time_ran_out.emit(sent)
	_flash_banner("¡Se acabó el tiempo! Llegan refuerzos" if sent > 0 else "¡Se acabó el tiempo!")


func _on_boss_spawned(boss: Boss) -> void:
	var multiplier: float = 1.0
	for condition: RunCondition in conditions:
		multiplier *= condition.boss_health_multiplier
	if multiplier == 1.0 or boss == null:
		return
	boss.scale_max_health(multiplier)


func _on_boss_defeated(_boss_data: BossData, _position: Vector2) -> void:
	if player != null and player.is_dead:
		return
	for condition: RunCondition in conditions:
		if condition.boss_reward_items <= 0 or item_pool == null or inventory == null:
			continue
		var owned: Array[StringName] = inventory.get_owned_ids()
		var picked: Array[ItemData] = item_pool.pick_random(condition.boss_reward_items, rng, owned,
				condition.boss_reward_min_rarity as ItemData.Rarity)
		if picked.is_empty():
			picked = item_pool.pick_boss(condition.boss_reward_items, rng, owned)
		for item: ItemData in picked:
			inventory.add_item(item)
			if hud != null and hud.has_method(&"show_item_toast"):
				hud.call(&"show_item_toast", item)
			condition_triggered.emit(condition, "%s: %s" % [condition.display_name, item.display_name])


## Max hull lost every few floors (counted from when each condition started).
func _apply_hull_loss() -> void:
	if player == null:
		return
	for i: int in conditions.size():
		var condition: RunCondition = conditions[i]
		if condition.max_hull_loss <= 0 or condition.max_hull_loss_every <= 0 or floors_active[i] < 0:
			continue
		if (floors_active[i] + 1) % condition.max_hull_loss_every != 0:
			continue
		var loss: int = mini(condition.max_hull_loss, player.max_hp - Balance.HULL_UNIT)
		if loss <= 0:
			continue
		player.max_hp -= loss
		var text: String = "%s: −%d de casco máximo" % [condition.display_name, loss]
		condition_triggered.emit(condition, text)
		_flash_banner(text)


## A banner for a couple of seconds (the run's own banners replace it).
func _flash_banner(text: String) -> void:
	if hud == null or not hud.has_method(&"show_banner") or not is_inside_tree():
		return
	hud.call(&"show_banner", text)
	await get_tree().create_timer(BANNER_TIME).timeout
	if is_instance_valid(hud) and hud.has_method(&"get_banner_text") \
			and hud.call(&"get_banner_text") == text:
		hud.call(&"hide_banner")


static func _format_number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else str(snappedf(value, 0.01))


func _restore_spawner() -> void:
	if spawner != null and _added_squad_chance > 0.0:
		spawner.extra_squad_chance = maxf(0.0, spawner.extra_squad_chance - _added_squad_chance)
	_added_squad_chance = 0.0


func _get_state() -> Node:
	return get_node_or_null(^"/root/GameState") if is_inside_tree() else null
