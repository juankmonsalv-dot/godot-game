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

signal conditions_changed(conditions: Array[RunCondition])
signal decision_started(event: DecisionEventData)
signal decision_resolved(event: DecisionEventData, choice: DecisionChoice, outcome: DecisionOutcome)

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

var rng := RandomNumberGenerator.new()
## Active conditions with the floors they have left (0 = rest of the run).
var conditions: Array[RunCondition] = []
var floors_left: PackedInt32Array = PackedInt32Array()
var seen_ids: Array[StringName] = []
## Money when there is no GameState (sandbox scenes run on their own).
var local_money: int = 0

var _added_squad_chance: float = 0.0


func _ready() -> void:
	rng.randomize()


## Maybe shows a decision event before `floor_number` and waits until the
## player closes it. Returns at once when there is none.
## `always` = the run map's decision node: skips the chance roll (the event
## still has to fit the floor and not repeat). Returns true if one was shown.
func run_before_floor(floor_number: int, always: bool = false) -> bool:
	var event: DecisionEventData = choose_event(floor_number, always)
	if event == null or screen == null:
		return false
	seen_ids.append(event.id)
	decision_started.emit(event)
	var tree: SceneTree = get_tree()
	var was_paused: bool = tree.paused
	tree.paused = true
	screen.open(event, get_money(), player.max_hp if player != null else 99)
	var index: int = await screen.choice_made
	screen.show_result(resolve(event, index))
	await screen.closed
	tree.paused = was_paused
	return true


func choose_event(floor_number: int, always: bool = false) -> DecisionEventData:
	if floor_number < 2:
		return null
	if forced_event != null:
		return forced_event
	if pool == null or (not always and rng.randf() >= chance):
		return null
	return pool.pick(floor_number, rng, seen_ids)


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
	var squad_chance: float = 0.0
	var result: WaveData = wave
	for condition: RunCondition in conditions:
		squad_chance += condition.extra_squad_chance
		if not condition.changes_wave():
			continue
		if result == wave:
			result = wave.duplicate() as WaveData
		result.enemy_health_multiplier *= condition.enemy_health_multiplier
		result.enemy_damage_multiplier *= condition.enemy_damage_multiplier
		result.enemy_speed_multiplier *= condition.enemy_speed_multiplier
		if condition.affix_chance_bonus > 0.0:
			result.affix_chance = minf(1.0, result.affix_chance + condition.affix_chance_bonus)
			if result.affixes.is_empty():
				result.affixes = condition.affixes.duplicate()
	if spawner != null and squad_chance > 0.0:
		var before: float = spawner.extra_squad_chance
		spawner.extra_squad_chance = minf(1.0, before + squad_chance)
		_added_squad_chance = spawner.extra_squad_chance - before
	return result


## The floor is over: adds the conditions' loot to `reward` (a new one when it
## is null and some condition pays) and counts the conditions down.
func end_floor(reward: EventReward) -> EventReward:
	_restore_spawner()
	for condition: RunCondition in conditions:
		if not condition.changes_reward():
			continue
		if reward == null:
			reward = EventReward.new()
		reward.loot_multiplier *= condition.loot_multiplier
		reward.bonus_items += condition.bonus_items
		reward.bonus_item_min_rarity = maxi(reward.bonus_item_min_rarity,
				condition.bonus_item_min_rarity) as ItemData.Rarity
	var changed: bool = false
	for i: int in range(conditions.size() - 1, -1, -1):
		if floors_left[i] <= 0:
			continue
		floors_left[i] -= 1
		if floors_left[i] == 0:
			conditions.remove_at(i)
			floors_left.remove_at(i)
		changed = true
	if changed:
		conditions_changed.emit(conditions)
	return reward


## Clears every condition (run restarted). Ship and hand changes stay.
func reset() -> void:
	_restore_spawner()
	conditions.clear()
	floors_left.clear()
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
	conditions_changed.emit(conditions)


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
			player.hp = maxi(1, player.hp + outcome.hull)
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


func _restore_spawner() -> void:
	if spawner != null and _added_squad_chance > 0.0:
		spawner.extra_squad_chance = maxf(0.0, spawner.extra_squad_chance - _added_squad_chance)
	_added_squad_chance = 0.0


func _get_state() -> Node:
	return get_node_or_null(^"/root/GameState") if is_inside_tree() else null
