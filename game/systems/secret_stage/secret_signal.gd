class_name SecretSignal
extends Node
## The hunt for the secret stage: three signal fragments, one per stage, in
## order, and each one costs something.
##   1. The stage 1 boss offers it among its items: taking it gives up the loot.
##   2. In stage 2 one of the next portals leads to a marked, harder elite.
##   3. In stage 3, clear a floor with enemies without losing hull.
## With all three, beating the last boss opens the rift (run_floor_end.gd).
## A run that starts on a later stage cannot find the first one.
## Contract: docs/architecture/contracts/secret_stage.md

signal fragment_found(count: int)
signal rift_opened()

const DATA_PATH: String = "res://data/secret_stage/secret_stage.tres"
const TOTAL: int = 3
const ELITE_TAG: StringName = &"secret_signal"

@export var data: SecretStageData
@export var run_map: RunMap
@export var player: Player
@export var spawner: WaveSpawner
## RunHud (typed loosely: scripts run by tests compile before the autoloads exist).
@export var hud: CanvasLayer

var fragments: int = 0
var is_rift_open: bool = false

var _target: MapNode
var _was_hit: bool = false
var _last_hp: int = 0
var _last_max_hp: int = 0


func _ready() -> void:
	if data == null:
		data = load(DATA_PATH) as SecretStageData
	if run_map != null:
		run_map.node_chosen.connect(_on_node_chosen)
		run_map.floor_finished.connect(_on_floor_finished)
		run_map.wave_modifiers.append(modify_wave)
	if spawner != null:
		spawner.wave_started.connect(func(_wave: WaveData) -> void: _was_hit = false)
	if player != null:
		_last_hp = player.hp
		_last_max_hp = player.max_hp
		player.hp_changed.connect(_on_hp_changed)
		# The hull a pact asks for is a price, not a hit.
		player.hull_paid.connect(func(amount: int) -> void: _last_hp -= amount)
	if hud != null:
		var counter := SignalCounter.new()
		counter.name = &"SignalCounter"
		hud.add_child(counter)
		counter.bind(self)
		if hud.has_method(&"get_event_panel"):
			var panel: EventPanel = hud.call(&"get_event_panel")
			var make_room: Callable = func() -> void:
				panel.make_room(SignalCounter.ROOM if counter.visible else 0.0)
			counter.visibility_changed.connect(make_room)
			make_room.call()


func is_complete() -> bool:
	return fragments >= TOTAL


## What to do next, for the HUD ("" while nothing has been found).
func get_hint() -> String:
	if fragments <= 0 or is_rift_open:
		return ""
	return data.complete_hint if is_complete() else data.hints[fragments]


func add_fragment() -> void:
	if is_complete():
		return
	fragments += 1
	Sfx.play(&"signal_fragment")
	if hud != null and hud.has_method(&"show_item_toast"):
		hud.call(&"show_item_toast", data.fragments[fragments - 1])
	fragment_found.emit(fragments)


# --- Fragment 1: give up the boss's loot --------------------------------------

## The items on offer after beating the boss of `stage`, with the fragment as
## one more choice when it can still be found.
func add_to_boss_offer(choices: Array[ItemData], stage: int) -> Array[ItemData]:
	if stage == 1 and fragments == 0 and not choices.is_empty():
		choices.append(data.fragments[0])
	return choices


## True if `item` was the fragment: it is not an item to keep.
func take_choice(item: ItemData) -> bool:
	if not is_fragment(item):
		return false
	add_fragment()
	return true


static func is_fragment(item: ItemData) -> bool:
	return item != null and String(item.id).begins_with("signal_fragment")


# --- Fragment 2: the marked elite ---------------------------------------------

func modify_wave(node: MapNode, wave: WaveData) -> WaveData:
	if not _is_marked(node):
		return wave
	var harder: WaveData = wave.duplicate() as WaveData
	harder.enemy_health_multiplier *= data.elite_health_multiplier
	if not harder.affixes.is_empty():
		harder.affix_chance = minf(1.0, harder.affix_chance + data.elite_affix_chance)
	return harder


func _on_node_chosen(node: MapNode) -> void:
	if _target != null and _target != node:
		_unmark()
	if node != null and _target == null and fragments == 1 and run_map.map.stage == 2:
		_mark_elite(node.next)


## Marks one of the next portals: an elite if there is one, else a plain wave
## becomes one. Never the boss, the merchant, a quest step or the last floor
## before the boss. If the ship flies elsewhere, the next floors try again.
func _mark_elite(nodes: Array[MapNode]) -> void:
	var best: MapNode = null
	for node: MapNode in nodes:
		if node.mandatory or node.quest_tag != &"" or node.row >= run_map.map.get_row_count() - 2:
			continue
		if node.type == MapNode.Type.ELITE:
			best = node
			break
		if best == null and node.type in [MapNode.Type.COMBAT, MapNode.Type.EVENT]:
			best = node
	if best == null:
		return
	best.type = MapNode.Type.ELITE
	best.quest_tag = ELITE_TAG
	best.quest_text = data.elite_text
	best.revealed = true
	_target = best


func _unmark() -> void:
	if _target.quest_tag == ELITE_TAG and not _target.visited:
		_target.quest_tag = &""
		_target.quest_text = ""
	_target = null


func _is_marked(node: MapNode) -> bool:
	return node != null and node == _target and node.quest_tag == ELITE_TAG


## The run went on past its end without the rift (endless floors): no more
## fragments, and the counter leaves the HUD.
func close() -> void:
	_target = null
	fragments = 0
	fragment_found.emit(0)


# --- Fragment 3: a clean floor ------------------------------------------------

func _on_hp_changed(hp: int, max_hp: int) -> void:
	if hp < _last_hp and max_hp == _last_max_hp:
		_was_hit = true
	_last_hp = hp
	_last_max_hp = max_hp


func _on_floor_finished(node: MapNode, cleared: bool) -> void:
	if not cleared:
		return
	if _is_marked(node):
		_target = null
		if fragments == 1:
			add_fragment()
	elif fragments == 2 and run_map.map.stage == 3 and not node.is_peaceful() and not _was_hit:
		add_fragment()


# --- The rift -----------------------------------------------------------------

## The run's floors with the secret stage at the end (a new list). The way in
## is a portal, not the usual silent start of a stage.
func open_rift(floors: Array[WaveData]) -> Array[WaveData]:
	is_rift_open = true
	var longer: Array[WaveData] = floors.duplicate()
	longer.append_array(data.floors)
	if run_map != null and not data.floors.is_empty():
		run_map.stage_generators[data.floors[0].stage] = data.generator
		run_map.entry_text = data.rift_text
	Sfx.play(&"rift_open")
	rift_opened.emit()
	return longer


## Stage number of the secret floors.
func get_stage() -> int:
	return data.floors[0].stage if not data.floors.is_empty() else 0
