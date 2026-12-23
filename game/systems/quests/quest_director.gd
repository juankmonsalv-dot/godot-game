class_name QuestDirector
extends Node
## Plays quest chains on the run map (one at a time). A decision outcome with
## `start_quest` begins one; then, for every step, the director marks one of
## the portals the player can fly to next (MapNode.quest_tag / quest_text,
## and its type), changes that floor's wave through RunMap.wave_modifiers and
## waits for RunMap.floor_finished. The trail is lost when the player flies
## through any other portal: following the signal is the price of the reward.
## A step that starts with no portal ahead (right after a boss) waits for the
## first floor of the next stage, which the run picks at random, and marks one
## of the portals after it. The mandatory merchant is never marked either: the
## step waits and marks a portal after it. Steps never turn the boss into something else.

signal quest_started(quest: QuestData)
signal step_started(quest: QuestData, index: int, node: MapNode)
signal step_completed(quest: QuestData, index: int)
signal quest_completed(quest: QuestData, reward: ItemData)
signal quest_failed(quest: QuestData)

@export var run_map: RunMap
@export var decisions: DecisionDirector
@export var inventory: ItemInventory
@export var item_pool: ItemPool
## RunHud (typed loosely: scripts run by tests compile before the autoloads exist).
@export var hud: CanvasLayer

var rng := RandomNumberGenerator.new()
## Active quest (null = none) and the step being followed.
var quest: QuestData
var step_index: int = -1
## Node the current step points at (null = waiting for the next map).
var target: MapNode
var completed_ids: Array[StringName] = []
var failed_ids: Array[StringName] = []
## Money when there is no GameState (tests).
var local_money: int = 0


func _ready() -> void:
	rng.randomize()
	if run_map != null:
		run_map.node_chosen.connect(_on_node_chosen)
		run_map.floor_finished.connect(_on_floor_finished)
		run_map.wave_modifiers.append(modify_wave)
	if decisions != null:
		decisions.decision_resolved.connect(_on_decision_resolved)


## Starts `data` now. False if another quest is running or it has no steps.
func start(data: QuestData) -> bool:
	if data == null or quest != null or data.steps.is_empty():
		return false
	quest = data
	step_index = 0
	target = null
	quest_started.emit(quest)
	_mark_step(_next_candidates())
	return true


func is_active() -> bool:
	return quest != null


func get_step() -> QuestStep:
	if quest == null or step_index < 0 or step_index >= quest.steps.size():
		return null
	return quest.steps[step_index]


## "Nave abandonada 2/3: el guardián" (HUD, debug).
func describe() -> String:
	var step: QuestStep = get_step()
	if step == null:
		return ""
	return "%s %d/%d: %s" % [quest.title, step_index + 1, quest.steps.size(), step.title]


## RunMap wave modifier: the marked node plays the step's wave.
func modify_wave(node: MapNode, wave: WaveData) -> WaveData:
	if quest == null or node == null or node != target or node.type == MapNode.Type.BOSS:
		return wave
	var step: QuestStep = get_step()
	return step.apply_to(wave) if step != null else wave


## Gives up the active quest (the run ended, debug).
func abandon() -> void:
	if quest == null:
		return
	_clear_target()
	quest = null
	step_index = -1


func _on_decision_resolved(_event: DecisionEventData, _choice: DecisionChoice,
		outcome: DecisionOutcome) -> void:
	if outcome != null and outcome.start_quest != null:
		start(outcome.start_quest)


func _on_node_chosen(node: MapNode) -> void:
	if quest == null or node == target:
		return
	if target == null:
		# Waiting since the boss: the new stage's first floor points the way.
		if node != null:
			_mark_step(node.next)
		return
	_fail()


func _on_floor_finished(node: MapNode, cleared: bool) -> void:
	if quest == null or target == null or node != target:
		return
	if not cleared:
		_fail()
		return
	var done: QuestStep = get_step()
	step_completed.emit(quest, step_index)
	target = null
	step_index += 1
	if step_index >= quest.steps.size():
		_complete()
		return
	var message: String = "%s: %s completado" % [quest.title, done.title]
	if _mark_step(_next_candidates(), false):
		message = "%s\n%s" % [message, get_step().start_text]
	_banner(message)


func _next_candidates() -> Array[MapNode]:
	return run_map.get_next_nodes() if run_map != null else []


## Marks one of `candidates` for the current step. False when there is none
## yet (end of a stage: the next stage's first floor does it; mandatory
## merchant ahead: the merchant's own floor does it).
func _mark_step(candidates: Array[MapNode], show_banner: bool = true) -> bool:
	var step: QuestStep = get_step()
	candidates = candidates.filter(func(node: MapNode) -> bool: return not node.mandatory)
	if step == null or candidates.is_empty():
		return false
	target = pick_target(candidates, step.node_type, rng)
	if target.type != MapNode.Type.BOSS:
		target.type = step.node_type
	target.quest_tag = quest.id
	target.quest_text = step.map_text
	target.revealed = true
	step_started.emit(quest, step_index, target)
	if show_banner and step.start_text != "":
		_banner(step.start_text)
	return true


## The best node for a step: one already of `type`, else any fight, else any
## node but the boss, else the boss. Random among the best ones.
static func pick_target(candidates: Array[MapNode], type: MapNode.Type,
		random: RandomNumberGenerator) -> MapNode:
	var best: Array[MapNode] = []
	var best_rank: int = 99
	for node: MapNode in candidates:
		var rank: int = 3
		if node.type == type:
			rank = 0
		elif node.type != MapNode.Type.BOSS and not node.is_peaceful():
			rank = 1
		elif node.type != MapNode.Type.BOSS:
			rank = 2
		if rank < best_rank:
			best_rank = rank
			best.clear()
		if rank == best_rank:
			best.append(node)
	if best.is_empty():
		return null
	return best[random.randi_range(0, best.size() - 1)]


func _fail() -> void:
	var lost: QuestData = quest
	abandon()
	failed_ids.append(lost.id)
	quest_failed.emit(lost)
	if lost.fail_text != "":
		_banner(lost.fail_text)


func _complete() -> void:
	var done: QuestData = quest
	quest = null
	step_index = -1
	completed_ids.append(done.id)
	var reward: ItemData = _give_reward(done)
	quest_completed.emit(done, reward)
	if done.complete_text != "":
		_banner(done.complete_text)


func _give_reward(done: QuestData) -> ItemData:
	var item: ItemData = done.reward_item
	if inventory != null:
		if item != null and inventory.has_item(item.id):
			item = null
			if item_pool != null:
				var picked: Array[ItemData] = item_pool.pick_random(1, rng, inventory.get_owned_ids(),
						done.reward_item.rarity)
				if not picked.is_empty():
					item = picked[0]
		if item != null:
			inventory.add_item(item)
			if hud != null and hud.has_method(&"show_item_toast"):
				hud.call(&"show_item_toast", item)
			return item
	elif item != null:
		return item
	_add_money(done.fallback_money)
	return null


func _clear_target() -> void:
	if target != null and not target.visited:
		target.quest_tag = &""
		target.quest_text = ""
	target = null


func _banner(text: String) -> void:
	if hud != null and hud.has_method(&"show_banner"):
		hud.call(&"show_banner", text)


func _add_money(amount: int) -> void:
	var state: Node = get_node_or_null(^"/root/GameState") if is_inside_tree() else null
	if state != null:
		state.call(&"add_loot", amount, 0)
	else:
		local_money += amount
