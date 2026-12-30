extends SceneTree
## Endless floors after a win: the floors and curses EndlessRun makes, a pair of
## bosses in the spawner, and a whole run that wins, keeps jumping and falls.
## Run: godot --headless --path game -s res://tests/endless/endless_test.gd

const TEST_PATH: String = "user://endless_test.json"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean()
	var profile: Node = root.get_node(^"Profile")
	profile.file_path = TEST_PATH
	profile.show_notices = false
	profile.load_profile()
	_test_floors()
	_test_themes()
	_test_curses()
	_test_echo_guest(profile)
	_test_after_the_rift()
	await _test_boss_pair()
	await _test_scaled_bosses()
	await _test_way_home(profile)
	await _test_run(profile)
	await _test_after_the_true_ending()
	profile.reset()
	_clean()
	if _failures == 0:
		print("endless_test: OK")
	quit(1 if _failures > 0 else 0)


func _new_endless() -> EndlessRun:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return EndlessRun.new(20, rng)


func _test_floors() -> void:
	var endless: EndlessRun = _new_endless()
	var floors: Array[WaveData] = []
	floors.resize(20)
	endless.extend(floors, 60)
	_check(floors.size() == 60, "whole legs are added")
	for number: int in range(21, 61):
		var wave: WaveData = floors[number - 1]
		_check(wave.has_boss() == (number % 5 == 0), "boss every 5 floors (%d)" % number)
		_check((wave.partner_boss != null) == (number % 5 == 0 and number >= 30), "pairs from 30 (%d)" % number)
		_check(wave.partner_boss == null or wave.partner_boss.id != wave.boss.id, "a pair is two bosses (%d)" % number)
		_check(wave.get_total_enemies() <= 150, "no more ships than the late floors (%d: %d)" % [number, wave.get_total_enemies()])
	_check(floors[40].enemy_health_multiplier > 0.0 and floors[23].enemy_damage_multiplier > floors[20].enemy_damage_multiplier,
			"floors get harder")
	var source: WaveData = load("res://data/waves/floor_20.tres")
	_check(source.boss.max_health == 39900 and source.partner_boss == null, "the shared floors are not changed")


func _test_themes() -> void:
	var endless: EndlessRun = _new_endless()
	var floors: Array[WaveData] = []
	floors.resize(20)
	endless.extend(floors, 26)
	var first: EnemyTheme = endless.get_theme(21)
	var second: EnemyTheme = endless.get_theme(22)
	_check(first.id != second.id, "the two factions take turns")
	_check(first.squads.size() == second.squads.size(), "both bring the same squads")
	_check(endless.get_theme(23).id == first.id, "same factions in the leg")
	_check(not [first.id, second.id].has(endless.get_theme(26).id), "the next leg brings others")


func _test_curses() -> void:
	var endless: EndlessRun = _new_endless()
	_check(endless.is_leg_start(21) and endless.is_leg_start(26) and not endless.is_leg_start(25), "a curse every 5 floors")
	var seen: Dictionary = {}
	for i: int in 3:
		var event: DecisionEventData = endless.make_curse_event(21 + i * 5, 6)
		_check(event.choices.size() == 3, "three curses to choose from")
		for choice: DecisionChoice in event.choices:
			var curse: RunCondition = choice.outcomes[0].conditions[0]
			_check(curse.is_curse and curse.floors == 0, "%s is permanent" % curse.id)
			_check(not seen.has(curse.id), "new ones first (%s)" % curse.id)
			seen[curse.id] = true
	_check(endless.make_curse_event(36, 6).choices.size() == 3, "known ones come back when the new run out")
	for i: int in 6:
		for choice: DecisionChoice in endless.make_curse_event(41, 2).choices:
			_check(not [&"endless_cracked_hull", &"endless_rust"].has(choice.outcomes[0].conditions[0].id),
					"no hull curse for a ship with 2")


## A saved Echo can be one of the bosses: its own health, alone or in a pair,
## and only its defeat pays its items.
func _test_echo_guest(profile: Node) -> void:
	var build := EchoBuild.new()
	build.ship_id = &"fighter"
	build.ship_name = "Caza"
	var ship: ShipData = load("res://data/ships/fighter.tres")
	build.design = ship.design
	build.ability = ship.ability.id
	EchoVault.save_echo(profile, build)
	var endless: EndlessRun = _new_endless()
	endless.config = endless.config.duplicate() as EndlessConfig
	endless.config.guest_boss_chance = 1.0
	endless.guest_boss = func() -> BossData: return EchoVault.roll_boss(profile, RandomNumberGenerator.new())
	var floors: Array[WaveData] = []
	floors.resize(20)
	endless.extend(floors, 35)
	for number: int in [25, 30, 35]:
		_check(floors[number - 1].boss is EchoBossData and (floors[number - 1].boss as EchoBossData).build != null,
				"an Echo at %d" % number)
	_check(not floors[29].partner_boss is EchoBossData, "with another boss")
	_check(floors[24].boss.max_health > EchoVault.make_boss(build).max_health, "tougher with the depth")
	var director := EchoDirector.new()
	var offer := ItemOffer.new()
	director._profile = profile
	director._item_offer = offer
	director._build = build
	director._on_boss_defeated(floors[29].partner_boss, Vector2.ZERO)
	_check(EchoVault.has_echo(profile), "beating its partner does not count as beating it")
	director._on_boss_defeated(floors[29].boss, Vector2.ZERO)
	_check(not EchoVault.has_echo(profile), "beating it does")
	director.free()
	offer.free()


## Won in the secret stage (floor 24): the endless floors are not those again.
func _test_after_the_rift() -> void:
	var endless := EndlessRun.new(24, RandomNumberGenerator.new())
	var secret: SecretStageData = load(SecretSignal.DATA_PATH)
	var floors: Array[WaveData] = []
	floors.resize(20)
	floors.append_array(secret.floors)
	endless.extend(floors, 60)
	for number: int in range(25, floors.size() + 1):
		var wave: WaveData = floors[number - 1]
		_check(wave.stage <= 3 and wave.has_boss() == ((number - 24) % 5 == 0), "floor %d after the rift" % number)
		if wave.has_boss():
			_check(wave.boss.id != secret.floors[-1].boss.id, "the true boss is not repeated (%d)" % number)


func _test_boss_pair() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var spawner: WaveSpawner = (load("res://systems/waves/wave_spawner.tscn") as PackedScene).instantiate() \
			if ResourceLoader.exists("res://systems/waves/wave_spawner.tscn") else WaveSpawner.new()
	world.add_child(spawner)
	var target := Node2D.new()
	world.add_child(target)
	var wave := WaveData.new()
	wave.boss = load("res://data/bosses/forge.tres")
	wave.partner_boss = load("res://data/bosses/corsair.tres")
	var fallen: Array[StringName] = []
	var cleared: Array[int] = [0]
	spawner.boss_defeated.connect(func(boss: BossData, _at: Vector2) -> void: fallen.append(boss.id))
	spawner.wave_cleared.connect(func(_wave: WaveData) -> void: cleared[0] += 1)
	spawner.start_wave(wave, target)
	await process_frame
	var pair: Array[Boss] = spawner.get_bosses()
	_check(pair.size() == 2 and spawner.alive_count == 2, "both bosses arrive")
	if pair.size() < 2:
		world.free()
		return
	_check(pair[0].count_minions() == 0, "a partner is not a minion")
	await _until(func() -> bool: return pair[0].is_fighting and pair[1].is_fighting, 5.0)
	pair[0].apply_damage(999999)
	_check(fallen == ([&"forge"] as Array[StringName]) and cleared[0] == 0 and spawner.is_running, "the floor goes on with one left")
	_check(spawner.current_boss == pair[1], "the partner is the current boss")
	pair[1].apply_damage(999999)
	_check(fallen.size() == 2 and cleared[0] == 1, "both down: floor cleared once")
	spawner.start_wave(wave, target)
	spawner.stop_wave()
	_check(spawner.get_bosses().is_empty(), "stop_wave removes both")
	world.free()


## Whatever the health a boss was given, hitting its parts must bring it down
## (the Fortaleza and the Sanguijuela keep it in their parts).
func _test_scaled_bosses() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var spawner := WaveSpawner.new()
	world.add_child(spawner)
	var target := Node2D.new()
	world.add_child(target)
	for data: BossData in (load(EndlessRun.CONFIG_PATH) as EndlessConfig).bosses:
		var wave := WaveData.new()
		wave.boss = data.with_health(6000)
		spawner.start_wave(wave, target)
		var boss: Boss = spawner.current_boss
		_check(absi(boss.max_health - 6000) <= 5, "%s takes the health it is given" % data.id)
		boss.scale_max_health(1.35)
		_check(absi(boss.max_health - 8100) <= 12, "%s can be scaled after it appears" % data.id)
		await _until(func() -> bool: return boss.is_fighting, 5.0)
		var limit: int = Time.get_ticks_msec() + 6000
		while spawner.is_running and Time.get_ticks_msec() < limit:
			for part: Node in boss.find_children("*", "", true, false):
				if part is BossPart and part.is_active:
					part.take_damage(150)
			await process_frame
		_check(not spawner.is_running, "%s can be beaten through its parts" % data.id)
		spawner.stop_wave()
	world.free()


## A run whose only floor is the last boss.
func _open_run() -> Node:
	var game: Node = root.get_node(^"Game")
	game.set(&"selected_ship", load("res://data/ships/tank.tres"))
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	var floors: Array[WaveData] = [load("res://data/waves/floor_20.tres")]
	run.floors = floors
	run.floor_start_delay = 0.05
	root.add_child(run)
	current_scene = run
	(run.get_node("RouteDirector")).travel_enabled = false
	(run.get_node("EventDirector")).event_chance = 0.0
	(run.get_node("Player")).invulnerability_time = 0.0
	return run


func _beat_floor(run: Node) -> void:
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	await _until(func() -> bool: return spawner.is_running, 10.0)
	spawner.finish_wave()


func _test_way_home(profile: Node) -> void:
	var run: Node = _open_run()
	await _beat_floor(run)
	var route: Node = run.get_node("RouteDirector")
	await _until(func() -> bool: return route.portals.size() == 2, 5.0)
	_check(route.portals.size() == 2, "two portals after the win")
	_check(profile.get_stat(ProfileStats.RUNS_WON) == 1, "the win is already saved")
	route.choose(route.portals[0].node)
	await _until(func() -> bool: return run._summary_screen != null, 5.0)
	var summary: RunSummary = run.get_node("RunTracker").summary
	_check(run._summary_screen != null and summary.reason == RunSummary.Reason.VICTORY and summary.depth == 0, "home: victory")
	_check(profile.get_stat(ProfileStats.RUNS_WON) == 1, "counted once")
	run.free()


func _test_run(profile: Node) -> void:
	var run: Node = _open_run()
	await _beat_floor(run)
	var route: Node = run.get_node("RouteDirector")
	var state: Node = root.get_node(^"GameState")
	var decisions: Node = run.get_node("DecisionDirector")
	var player: Node = run.get_node("Player")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	await _until(func() -> bool: return route.portals.size() == 2, 5.0)
	(run.get_node("SecretSignal")).fragments = 2
	route.choose(route.portals[1].node)
	await _until(func() -> bool: return (run.get_node("RewardScreen")).visible, 5.0)
	_check((run.get_node("RewardScreen")).visible, "the boss still pays its loot")
	run.get_node("RewardScreen").get_node("%Choices").get_child(0).emit_signal(&"pressed")
	var offer: ItemOffer = run.get_node("ItemOffer")
	await _until(func() -> bool: return offer.is_open and not offer.get_screen().get_cards()[0].disabled, 5.0)
	await _until(func() -> bool:
		if offer.is_open and not offer.get_screen().get_cards().is_empty():
			offer.get_screen().get_cards()[0].emit_signal(&"pressed")  # ignored until the cards arm
		return not offer.is_open, 5.0)
	await _until(func() -> bool: return decisions.screen.is_open, 5.0)
	_check(decisions.screen.is_open and state.get(&"floor_number") == 2, "a curse before the first endless floor")
	var before: int = decisions.conditions.size()
	decisions.screen.choice_made.emit(0)
	await process_frame
	decisions.screen.close()
	_check(decisions.conditions.size() == before + 1, "the curse stays")
	_check((run.get_node("SecretSignal")).fragments == 0, "the hunt for the secret stage is over")
	(run.get_node("SecretSignal")).fragments = 3
	_check(not run._try_finish_with_victory(3) and not (run.get_node("SecretSignal")).is_rift_open,
			"an endless boss opens no rift")
	(run.get_node("SecretSignal")).fragments = 0
	await _until(func() -> bool: return spawner.is_running, 10.0)
	_check(spawner.is_running and spawner.current_theme != null and " + " in spawner.current_theme.display_name, "mixed fleet")
	_check(run.get_node("RunMap").map.get_last_floor() == 6, "the leg's map ends at its boss")
	_check(profile.get_stat(ProfileStats.ship_best(&"tank", RunSummary.DEPTH)) == 1, "depth saved while playing")
	await _until(func() -> bool:  # a random item may save the ship the first time
		HitSource.mark(&"chaser")
		player.take_damage(9999)
		return player.is_dead, 5.0)
	await _until(func() -> bool: return run._summary_screen != null, 5.0)
	var summary: RunSummary = run.get_node("RunTracker").summary
	_check(summary.reason == RunSummary.Reason.VICTORY and summary.depth == 1, "lost past the win: still a victory")
	_check(summary.killer == &"chaser", "and it says who did it (%s)" % summary.killer)
	_check(summary.is_record(RunSummary.DEPTH), "depth record")
	_check(profile.get_stat(ProfileStats.RUNS_WON) == 2, "one win per run")
	run.free()
	paused = false


## The true boss falls: its ending first, then the same two portals, and the
## endless floors leave the scenery of the secret stage.
func _test_after_the_true_ending() -> void:
	var run: Node = _open_run()
	var secret: SecretSignal = run.get_node("SecretSignal")
	secret.fragments = SecretSignal.TOTAL
	secret.is_rift_open = true
	var last: Array[WaveData] = [secret.data.floors[-1]]
	run.floors = last
	await _beat_floor(run)
	await _until(func() -> bool: return run._origin_ending != null, 5.0)
	var route: Node = run.get_node("RouteDirector")
	_check(run._origin_ending != null and route.portals.is_empty(), "the true ending comes first")
	if run._origin_ending != null:
		run._origin_ending.closed.emit()
	await _until(func() -> bool: return route.portals.size() == 2, 5.0)
	_check(route.portals.size() == 2 and not paused, "then the two portals")
	if route.portals.size() == 2:
		route.choose(route.portals[1].node)
		await _until(func() -> bool: return run._endless != null, 5.0)
	_check(run._endless != null, "it keeps jumping")
	_check((run.get_node("Background") as PixelBackdrop)._stage == 3, "back in the scenery of stage 3")
	run.free()
	paused = false


func _until(condition: Callable, seconds: float) -> void:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < limit:
		await process_frame


func _clean() -> void:
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: ", what)
