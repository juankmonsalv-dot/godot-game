extends SceneTree
## Simulates a run by code, without combat: floor by floor it applies only the
## real rewards (card choice, loot, item offer, boss loot) and screenshots the
## run scene at chosen floors. Picks are random among the real offers.
## Run (needs a display): godot --path game --resolution 1280x720 -s res://tests/run/run_journey_sim.gd -- <out_dir>

## Screenshot after finishing these floors (0 = run start).
const SHOTS: Array[int] = [0, 7, 17]
const GIF_FRAMES: int = 36  # 3 s at 12 fps
const BOSS_FLOORS: Array[int] = [7, 14]

var _log: PackedStringArray = []


func _initialize() -> void:
	var out: String = "/tmp/journey"
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	RunMap.auto_pick = true
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	var floors: Array[WaveData] = run.floors.duplicate()
	var no_floors: Array[WaveData] = []
	run.floors = no_floors  # no waves: the sim moves the floors itself
	var reward_pool: CardPool = run.reward_pool
	var item_pool: ItemPool = run.item_pool
	var per_offer: int = run.items_per_offer
	var boss_mult: int = run.boss_loot_multiplier
	root.add_child(run)
	current_scene = run
	var gs: Node = root.get_node("GameState")
	var hand: CardHand = run.get_node("CardHand")
	var inv: ItemInventory = run.get_node("ItemInventory")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	print("run loaded")
	await create_timer(1.0).timeout
	for n: int in range(0, 20):
		if n > 0:
			var boss: bool = n in BOSS_FLOORS
			var mult: float = float(boss_mult if boss else 1)
			gs.call(&"add_loot", roundi(float(10 + 5 * n) * mult * inv.money_multiplier),
					roundi(float(2 + n) * mult * inv.minerals_multiplier))
			var cards: Array[CardData] = reward_pool.pick_random(3, rng, CardPool.progress_for_floor(n))
			hand.add_card_to_collection(cards[rng.randi() % cards.size()])
			var owned: Array[StringName] = inv.get_owned_ids()
			var stage: int = floors[mini(n, floors.size() - 1)].stage
			var choices: Array[ItemData] = []
			if boss:
				choices = item_pool.pick_boss(1, rng, owned)
				for it: ItemData in choices:
					owned.append(it.id)
			var leg: int = 0 if choices.any(func(i: ItemData) -> bool: return i.rarity == ItemData.Rarity.LEGENDARY) else 1
			choices.append_array(item_pool.pick_random(per_offer + (1 if boss else 0) - choices.size(), rng, owned, ItemData.Rarity.FILLER, stage, leg))
			if not choices.is_empty():
				inv.add_item(choices[rng.randi() % choices.size()])
			gs.call(&"advance_floor")
		print("floor ", n)
		if n in SHOTS:
			hand.start_floor()
			await create_timer(1.0).timeout
			Input.action_press(&"shoot")
			var size: Vector2 = Vector2(root.get_visible_rect().size)
			for i: int in GIF_FRAMES:
				var ev := InputEventMouseMotion.new()
				var a: float = float(i) / float(GIF_FRAMES) * TAU
				ev.position = size * 0.5 + Vector2(cos(a), sin(a)) * 350.0
				ev.global_position = ev.position
				Input.parse_input_event(ev)
				await create_timer(1.0 / 12.0).timeout
				var img: Image = root.get_viewport().get_texture().get_image()
				img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
				img.save_png("%s/f%02d_%03d.png" % [out, n, i])
			Input.action_release(&"shoot")
			var by: Array[int] = [0, 0, 0, 0]
			var names: PackedStringArray = []
			for it: ItemData in inv.items:
				by[it.rarity] += 1
				names.append("%s(R%d)" % [it.id, it.rarity])
			var cnames: PackedStringArray = []
			for c: CardData in hand.collection:
				cnames.append(str(c.get(&"id")))
			_log.append("AFTER FLOOR %d | items %d [F/U/K/L=%s] | cards %d | money %s | %s | %s" % [
					n, inv.items.size(), by, hand.collection.size(), gs.get(&"money"), ",".join(names), ",".join(cnames)])
			hand.end_floor()
	var f: FileAccess = FileAccess.open(out + "/summary.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	f.close()
	quit(0)
