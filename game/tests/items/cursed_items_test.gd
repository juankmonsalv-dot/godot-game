extends SceneTree
## Automatic checks for the cursed items (issue #73): each one gives its
## reward, its curse becomes an active RunCondition of the DecisionDirector and
## the curse changes the next floors (time limit with reinforcements, tougher
## bosses that drop a legendary, variants that grow, max hull lost, Titan
## floor). Also the red look: pickup text, icons and the list of effects.
## Run: godot --headless --path game -s res://tests/items/cursed_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const PICKUP_SCENE: PackedScene = preload("res://entities/items/item_pickup.tscn")
const CONDITION_LIST_SCENE: PackedScene = preload("res://ui/hud/condition_list.tscn")
const TURRET: EnemyData = preload("res://data/enemies/turret.tres")
const FORTRESS: BossData = preload("res://data/bosses/fortress.tres")
const TITAN: EnemyAffix = preload("res://data/enemies/affixes/titan.tres")
const ITEMS_DIR: String = "res://data/items/"
## id → rarity (ItemData.Rarity).
const CURSED: Dictionary = {
	&"tyrant_crown": 2, &"broken_clock": 1, &"hunter_mark": 2,
	&"void_contract": 3, &"scrap_hunger": 1, &"dark_twin": 3,
}

var _failures: int = 0


class Setup:
	var world: Node2D
	var player: Player
	var spawner: WaveSpawner
	var scrap: ScrapField
	var inventory: ItemInventory
	var director: DecisionDirector


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	_test_tyrant_crown()
	await _test_broken_clock()
	_test_hunter_mark()
	_test_void_contract()
	_test_scrap_hunger()
	await _test_dark_twin()
	_test_gained_mid_floor()
	await _test_condition_list()
	await _test_pickup_shows_curse()
	print("Cursed items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _item(id: String) -> ItemData:
	return load(ITEMS_DIR + id + ".tres") as ItemData


func _setup() -> Setup:
	var s := Setup.new()
	s.world = Node2D.new()
	root.add_child(s.world)
	current_scene = s.world
	s.player = PLAYER_SCENE.instantiate()
	s.player.invulnerability_time = 0.0
	s.world.add_child(s.player)
	s.spawner = WaveSpawner.new()
	s.spawner.prewarm_count = 8
	s.spawner.rng_seed = 5
	s.world.add_child(s.spawner)
	s.scrap = ScrapField.new()
	s.scrap.target = s.player
	s.world.add_child(s.scrap)
	s.inventory = ItemInventory.new()
	s.inventory.player = s.player
	s.inventory.spawner = s.spawner
	s.inventory.scrap_field = s.scrap
	s.world.add_child(s.inventory)
	s.director = DecisionDirector.new()
	s.director.player = s.player
	s.director.inventory = s.inventory
	s.director.spawner = s.spawner
	s.director.item_pool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	s.world.add_child(s.director)
	root.get_node(^"GameState").call(&"reset")
	return s


func _teardown(s: Setup) -> void:
	s.spawner.stop_wave()
	s.world.free()


## A wave with one squad of `count` turrets.
func _wave(count: int = 2) -> WaveData:
	var member := SquadMember.new()
	member.enemy = TURRET
	member.count = count
	var squad := SquadData.new()
	squad.members.append(member)
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	var wave := WaveData.new()
	wave.spawns.append(spawn)
	return wave


func _test_catalog() -> void:
	var pool: ItemPool = load(ITEMS_DIR + "item_pool.tres") as ItemPool
	var in_pool: Array[StringName] = []
	for item: ItemData in pool.items:
		in_pool.append(item.id)
	for id: StringName in CURSED:
		var item: ItemData = _item(id)
		_check(item != null and item.id == id, "%s loads" % id)
		if item == null:
			continue
		_check(in_pool.has(id), "%s is in the item pool" % id)
		_check(item.rarity == CURSED[id], "%s has rarity %d" % [id, CURSED[id]])
		_check(item.is_cursed() and item.curses.all(func(c: RunCondition) -> bool: return c.is_curse),
				"%s carries curses marked as curses" % id)
		_check(item.get_curse_text() != "", "%s has a curse text to read before taking it" % id)
		_check(ItemIconDesigns.has_design(ItemIcon.design_of(item)), "%s has its own icon" % id)
	var plain: ItemData = _item("twin_barrel")
	_check(not plain.is_cursed() and plain.get_curse_text() == "", "normal items are not cursed")


func _test_tyrant_crown() -> void:
	var s := _setup()
	s.inventory.add_item(_item("tyrant_crown"))
	_check(is_equal_approx(s.inventory.money_multiplier, 2.0), "Corona del tirano: money x2")
	_check(s.director.get_floors_left(&"tyrant_crown") == 0, "Corona: its curse lasts the whole run")
	for floor_number: int in 3:
		var wave: WaveData = s.director.apply_to_wave(_wave())
		_check(is_equal_approx(wave.enemy_health_multiplier, 1.25),
				"Corona: floor %d enemies have +25 %% health (%.2f)" % [floor_number + 1, wave.enemy_health_multiplier])
		s.director.end_floor(null)
	_teardown(s)


func _test_broken_clock() -> void:
	var s := _setup()
	s.inventory.add_item(_item("broken_clock"))
	var curse: RunCondition = s.director.conditions[0]
	_check(curse.id == &"broken_clock" and is_equal_approx(curse.time_limit, 60.0), "Reloj roto: 60 s per floor")
	# Cleared in time: double reward.
	s.spawner.start_wave(s.director.apply_to_wave(_wave()), s.player)
	_check(is_equal_approx(s.director.get_time_left(), 60.0), "the clock starts with the wave")
	await _frames(3)
	_check(s.director.get_time_left() < 60.0, "the clock runs down during the wave")
	var reward: EventReward = s.director.end_floor(null)
	_check(reward != null and is_equal_approx(reward.loot_multiplier, 2.0), "cleared in time: loot x2")
	_check(s.director.get_time_left() < 0.0, "the clock stops after the floor")
	# Too late: reinforcements and no bonus.
	var ran_out: Array[int] = []
	s.director.time_ran_out.connect(func(squads: int) -> void: ran_out.append(squads))
	s.spawner.start_wave(s.director.apply_to_wave(_wave()), s.player)
	var before: int = s.spawner.alive_count
	s.director._time_left = 0.0001  # Skip the minute.
	for i: int in 30:
		if not ran_out.is_empty():
			break
		await process_frame
	_check(ran_out == [2], "time out: 2 reinforcement squads sent (%s)" % [ran_out])
	_check(s.spawner.alive_count == before + 4, "the reinforcements are on the field (%d → %d)" % [before, s.spawner.alive_count])
	reward = s.director.end_floor(null)
	_check(reward == null or is_equal_approx(reward.loot_multiplier, 1.0), "too late: no bonus")
	# Paused game: the clock waits.
	s.spawner.start_wave(s.director.apply_to_wave(_wave()), s.player)
	paused = true
	var left: float = s.director.get_time_left()
	await _frames(3)
	_check(is_equal_approx(s.director.get_time_left(), left), "the clock waits while the game is paused")
	paused = false
	s.director.end_floor(null)
	_teardown(s)


func _test_hunter_mark() -> void:
	var s := _setup()
	s.inventory.add_item(_item("hunter_mark"))
	var boss := Boss.new()
	boss.data = FORTRESS
	boss.max_health = 100
	boss.health = 100
	s.spawner.boss_spawned.emit(boss)
	_check(boss.max_health == 150 and boss.health == 150, "Marca de cazador: bosses +50 %% health (%d)" % boss.max_health)
	boss.free()
	var count: int = s.inventory.items.size()
	s.spawner.boss_defeated.emit(FORTRESS, Vector2.ZERO)
	var got: ItemData = s.inventory.items.back()
	_check(s.inventory.items.size() == count + 1 and got.rarity == ItemData.Rarity.LEGENDARY,
			"a defeated boss drops a legendary item (%s)" % got.display_name)
	_teardown(s)


func _test_void_contract() -> void:
	var s := _setup()
	s.inventory.add_item(_item("void_contract"))
	var chances: Array[float] = []
	for floor_number: int in 3:
		var wave: WaveData = s.director.apply_to_wave(_wave())
		chances.append(snappedf(wave.affix_chance, 0.001))
		var reward: EventReward = s.director.end_floor(null)
		_check(reward != null and reward.bonus_items == 1, "Contrato: +1 item in the offer on floor %d" % (floor_number + 1))
	var expected_chances: Array[float] = [0.1, 0.2, 0.3]
	_check(chances == expected_chances, "Contrato: variants +10 %% per floor, cumulative (%s)" % [chances])
	_check(s.director.apply_to_wave(_wave()).affixes.size() == 3, "Contrato: brings its own variants")
	_teardown(s)


func _test_scrap_hunger() -> void:
	var s := _setup()
	var start_hp: int = s.player.max_hp
	s.inventory.add_item(_item("scrap_hunger"))
	_check(is_equal_approx(s.scrap.value_multiplier, 3.0), "Hambre de chatarra: scrap x3")
	var hull: Array[int] = []
	for floor_number: int in 6:
		s.director.apply_to_wave(_wave())
		s.director.end_floor(null)
		hull.append((start_hp - s.player.max_hp) / Balance.HULL_UNIT)
	var expected_hull: Array[int] = [0, 0, 1, 1, 1, 2]
	_check(hull == expected_hull, "Hambre: −1 block of max hull every 3 floors (%s)" % [hull])
	_teardown(s)


func _test_dark_twin() -> void:
	var s := _setup()
	s.inventory.add_item(_item("dark_twin"))
	await _frames(1)
	_check(s.inventory.doubled_ids.is_empty(), "Gemelo oscuro does not double itself")
	var next: ItemData = _item("twin_barrel")
	s.inventory.add_item(next)
	await _frames(1)
	_check(s.inventory.is_doubled(&"twin_barrel"), "Gemelo oscuro: the next item counts twice")
	s.inventory.add_item(_item("ricochet"))
	await _frames(1)
	_check(not s.inventory.is_doubled(&"ricochet"), "only the next item, not the one after")
	var wave: WaveData = s.director.apply_to_wave(_wave(4))
	_check(wave.affixes.size() == 1 and wave.affixes[0] == TITAN and is_equal_approx(wave.affix_chance, 1.0),
			"Gemelo: the next floor every enemy is a Titan")
	s.spawner.start_wave(wave, s.player)
	var titans: int = 0
	for enemy: Enemy in s.spawner.get_active_enemies():
		if enemy.affix == TITAN:
			titans += 1
	_check(titans == 4, "the floor's enemies spawn as Titans (%d of 4)" % titans)
	s.director.end_floor(null)
	_check(s.director.get_floors_left(&"dark_twin") == -1, "the Titan floor lasts one floor")
	_check(s.director.apply_to_wave(_wave()).affix_chance == 0.0, "the floor after is normal")
	_teardown(s)


## Debug panel: an item given in the middle of a floor counts from the next one.
func _test_gained_mid_floor() -> void:
	var s := _setup()
	s.director.apply_to_wave(_wave())
	s.inventory.add_item(_item("dark_twin"))
	s.director.end_floor(null)
	_check(s.director.get_floors_left(&"dark_twin") == 1, "a curse gained mid-floor is still waiting")
	_check(s.director.apply_to_wave(_wave()).affix_chance == 1.0, "and hits the next floor")
	_teardown(s)


func _test_condition_list() -> void:
	var s := _setup()
	var list: ConditionList = CONDITION_LIST_SCENE.instantiate()
	s.world.add_child(list)
	list.bind(s.director)
	s.inventory.add_item(_item("tyrant_crown"))
	s.inventory.add_item(_item("broken_clock"))
	await _frames(1)
	var texts: PackedStringArray = _list_texts(list)
	_check(texts.size() >= 2 and texts[0].begins_with("Corona del tirano"), "the curses show in the list of effects (%s)" % [texts])
	var label: Label = list.get_node(^"%Box").get_child(0) as Label
	_check(label.get_theme_color(&"font_color") == ConditionList.CURSE_COLOR, "in red")
	s.spawner.start_wave(s.director.apply_to_wave(_wave()), s.player)
	await _frames(1)
	texts = _list_texts(list)
	_check(texts.size() >= 2 and texts[1] == "Reloj roto (60 s)", "the clock shows its seconds (%s)" % [texts])
	s.director.end_floor(null)
	_teardown(s)


func _list_texts(list: ConditionList) -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for child: Node in list.get_node(^"%Box").get_children():
		if not child.is_queued_for_deletion():
			texts.append((child as Label).text)
	return texts


func _test_pickup_shows_curse() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var cursed: ItemPickup = PICKUP_SCENE.instantiate()
	cursed.item = _item("hunter_mark")
	world.add_child(cursed)
	var plain: ItemPickup = PICKUP_SCENE.instantiate()
	plain.item = _item("twin_barrel")
	world.add_child(plain)
	await _frames(2)
	var curse_label: Label = cursed.get_node(^"CurseLabel")
	_check(curse_label.visible and curse_label.text.begins_with("Maldición:"), "the pickup shows its curse (%s)" % curse_label.text)
	_check(curse_label.position.y >= (cursed.get_node(^"DescriptionLabel") as Label).position.y + 10.0,
			"the curse line sits under the description")
	_check(not (plain.get_node(^"CurseLabel") as Label).visible, "normal pickups have no curse line")
	world.free()
