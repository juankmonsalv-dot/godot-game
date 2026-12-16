extends SceneTree
## Fast run simulator, no combat and no rendering: plays N runs floor by floor,
## applying only the real rewards (card choice, loot, item offer, boss loot),
## and reports each run at checkpoints (before/after bosses). Finds synergies
## (projectile stats, DPS index) and item errors (script errors show on stderr).
## Run: godot --headless --path game -s res://tests/run/run_sim.gd -- --runs=10 --seed=1 [--rare=3.0] [--start=beam_emitter] --out=/tmp/run_sim
## Output: <out>/runs.csv (one row per run and checkpoint) and <out>/report.md.

## Floors after which a checkpoint is taken: pre-boss and post-boss of each boss.
const CHECKPOINTS: Dictionary = {6: "pre_boss1", 7: "post_boss1", 13: "pre_boss2", 14: "post_boss2", 19: "pre_boss3"}
const BOSS_FLOORS: Array[int] = [7, 14, 20]
const LAST_FLOOR: int = 19

var _rows: PackedStringArray = ["run,checkpoint,items,filler,upgrade,key,legendary,cards,money,max_hp,dps_index,barrels,bounces,chain,pierce,homing,crit,attack_speed,items_list"]
var _pick_count: Dictionary = {}
var _dps: Dictionary = {}
var _best: Dictionary = {}
## Multiplier on KEY and LEGENDARY weights (simulation only; 1 = the real game).
var _rare_boost: float = 1.0
var _boosted: bool = false
## Item every simulated run starts with (e.g. beam_emitter), empty = none.
var _start_item: StringName = &""
var _starts: Dictionary = {}


func _initialize() -> void:
	var runs: int = 10
	var base_seed: int = 1
	var out: String = "/tmp/run_sim"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			runs = int(arg.get_slice("=", 1))
		elif arg.begins_with("--seed="):
			base_seed = int(arg.get_slice("=", 1))
		elif arg.begins_with("--rare="):
			_rare_boost = float(arg.get_slice("=", 1))
		elif arg.begins_with("--start="):
			_start_item = StringName(arg.get_slice("=", 1))
		elif arg.begins_with("--out="):
			out = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(out)
	RunMap.auto_pick = true
	_main(runs, base_seed, out)


func _main(runs: int, base_seed: int, out: String) -> void:
	for r: int in runs:
		await _play_run(r + 1, base_seed + r)
	var f: FileAccess = FileAccess.open(out + "/runs.csv", FileAccess.WRITE)
	f.store_string("\n".join(_rows) + "\n")
	f.close()
	var report: FileAccess = FileAccess.open(out + "/report.md", FileAccess.WRITE)
	report.store_string(_report(runs))
	report.close()
	print("run_sim: %d runs written to %s" % [runs, out])
	quit(0)


func _play_run(run_id: int, run_seed: int) -> void:
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	var floors: Array[WaveData] = run.floors.duplicate()
	var no_floors: Array[WaveData] = []
	run.floors = no_floors  # no waves: the sim moves the floors itself
	var reward_pool: CardPool = run.reward_pool
	var item_pool: ItemPool = run.item_pool
	var per_offer: int = run.items_per_offer
	var boss_mult: int = run.boss_loot_multiplier
	if _rare_boost != 1.0 and not _boosted:
		_boosted = true
		for weights: PackedFloat32Array in item_pool.stage_rarity_weights:
			for tier: int in [ItemData.Rarity.KEY, ItemData.Rarity.LEGENDARY]:
				if tier < weights.size():
					weights[tier] *= _rare_boost
	root.add_child(run)
	current_scene = run
	var gs: Node = root.get_node("GameState")
	var hand: CardHand = run.get_node("CardHand")
	var inv: ItemInventory = run.get_node("ItemInventory")
	var player: Player = run.get_node("Player")
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	await process_frame
	await process_frame
	if _start_item != &"":
		# A comma list gives each run its own starting item, in turn.
		var starts: PackedStringArray = String(_start_item).split(",", false)
		var start_id: String = starts[(run_id - 1) % starts.size()]
		for it: ItemData in item_pool.items:
			if it.id == StringName(start_id):
				inv.add_item(it)
				_starts[run_id] = start_id
	for n: int in range(1, LAST_FLOOR + 1):
		var boss: bool = n in BOSS_FLOORS
		var mult: float = float(boss_mult if boss else 1)
		gs.call(&"add_loot", roundi(float(10 + 5 * n) * mult * inv.money_multiplier),
				roundi(float(2 + n) * mult * inv.minerals_multiplier))
		var cards: Array[CardData] = reward_pool.pick_random(3, rng, CardPool.progress_for_floor(n))
		if not cards.is_empty():
			hand.add_card_to_collection(cards[rng.randi() % cards.size()])
		var owned: Array[StringName] = inv.get_owned_ids()
		var stage: int = floors[mini(n, floors.size() - 1)].stage
		var choices: Array[ItemData] = []
		if boss:
			choices = item_pool.pick_boss(1, rng, owned)
			for it: ItemData in choices:
				owned.append(it.id)
		var legendaries: int = 1
		for it: ItemData in choices:
			if it.rarity == ItemData.Rarity.LEGENDARY:
				legendaries = 0
		choices.append_array(item_pool.pick_random(per_offer + (1 if boss else 0) - choices.size(), rng,
				owned, ItemData.Rarity.FILLER, stage, legendaries))
		if not choices.is_empty():
			var picked: ItemData = choices[rng.randi() % choices.size()]
			var before: int = inv.items.size()
			inv.add_item(picked)
			if inv.items.size() != before + 1:
				push_error("run %d floor %d: item %s was not added" % [run_id, n, picked.id])
			_pick_count[picked.id] = int(_pick_count.get(picked.id, 0)) + 1
		gs.call(&"advance_floor")
		await process_frame
		if n in CHECKPOINTS:
			_checkpoint(run_id, CHECKPOINTS[n], inv, hand, player, gs)
	run.queue_free()
	await process_frame
	await process_frame


func _checkpoint(run_id: int, label: String, inv: ItemInventory, hand: CardHand, player: Player, gs: Node) -> void:
	var by: Array[int] = [0, 0, 0, 0]
	var names: PackedStringArray = []
	for it: ItemData in inv.items:
		by[it.rarity] += 1
		names.append(str(it.id))
	var s: ProjectileStats = player.get_projectile_stats()
	var dps: float = s.damage * float(s.barrels * s.count) * player.attack_speed * (1.0 + s.crit_chance * (s.crit_multiplier - 1.0))
	_rows.append("%d,%s,%d,%d,%d,%d,%d,%d,%s,%d,%.1f,%d,%d,%d,%d,%.1f,%.2f,%.2f,%s" % [run_id, label, inv.items.size(),
			by[0], by[1], by[2], by[3], hand.collection.size(), gs.get(&"money"), player.max_hp, dps,
			s.barrels, s.bounces, s.chain_jumps, s.pierce, s.homing_turn_rate, s.crit_chance, player.attack_speed,
			"|".join(names)])
	if not _dps.has(label):
		_dps[label] = []
	(_dps[label] as Array).append(dps)
	if not _best.has(label) or dps > float(_best[label][0]):
		_best[label] = [dps, run_id, "|".join(names)]


func _report(runs: int) -> String:
	var lines: PackedStringArray = ["# Simulación de %d runs sin combate" % runs, "",
			"| Checkpoint | DPS mín | DPS media | DPS máx | Run con más DPS |", "|---|---|---|---|---|"]
	for label: String in CHECKPOINTS.values():
		var values: Array = _dps.get(label, [])
		if values.is_empty():
			continue
		var lo: float = values.min()
		var hi: float = values.max()
		var avg: float = 0.0
		for v: float in values:
			avg += v
		lines.append("| %s | %.1f | %.1f | %.1f | run %d |" % [label, lo, avg / values.size(), hi, _best[label][1]])
	lines.append("")
	lines.append("## Objetos más elegidos (suma de todas las runs)")
	var ids: Array = _pick_count.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return _pick_count[a] > _pick_count[b])
	for id: Variant in ids.slice(0, 15):
		lines.append("- %s: %d" % [id, _pick_count[id]])
	lines.append("")
	lines.append("## Mejor build por checkpoint (más DPS)")
	for label: String in CHECKPOINTS.values():
		if _best.has(label):
			lines.append("- %s (run %d): %s" % [label, _best[label][1], str(_best[label][2]).replace("|", ", ")])
	return "\n".join(lines) + "\n"
