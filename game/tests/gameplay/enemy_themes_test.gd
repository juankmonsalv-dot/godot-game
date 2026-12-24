extends SceneTree
## Enemy themes: catalog loads, weights favor the floor's stage, a floor brings no enemies of
## other factions and keeps its threat, bosses bring their theme, places favor their squads,
## jammer locks a card and siphon drains energy.
## Run: godot --headless --path game -s res://tests/gameplay/enemy_themes_test.gd

var _failed: bool = false


func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var themes: Array[EnemyTheme] = ThemeCatalog.get_themes()
	_check(themes.size() == 13, "13 themes expected, got %d" % themes.size())
	for stage: int in [1, 2, 3]:
		var own: int = 0
		for n: int in 400:
			if ThemeCatalog.pick_theme(stage, rng).stage == stage:
				own += 1
		_check(own > 240, "stage %d: own-stage themes should dominate (%d/400)" % [stage, own])
	for theme: EnemyTheme in themes:
		for squad: SquadData in theme.squads:
			_check(squad != null and EnemyTheme.squad_threat(squad) > 0, "%s: squad without threat" % theme.id)
			for member: SquadMember in squad.members:
				_check(member.enemy.theme in [&"", theme.id] or (theme.id == &"pirates" and member.enemy.id == &"sniper"),
						"%s: %s belongs to %s" % [squad.id, member.enemy.id, member.enemy.theme])
	await process_frame
	_check_floors()
	await _check_card_attacks()
	print("enemy_themes_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


## Every floor, many times: one faction (plus neutral ships) and about the threat of its lines.
func _check_floors() -> void:
	var spawner := WaveSpawner.new()
	spawner.themes_enabled = true
	root.add_child(spawner)
	var rolls: WaveRolls = spawner._rolls
	spawner._rng.seed = 11
	for floor_number: int in range(1, 21):
		var wave: WaveData = load("res://data/waves/floor_%02d.tres" % floor_number)
		var strangers: int = 0
		var threat: Array[float] = [0.0, 0.0]  # without and with themes
		var unthemed: int = 0
		for run: int in 300:
			for with_theme: int in 2:
				unthemed += 0 if rolls.roll_theme(wave, WaveSpawner.TimelineMode.ONCE) else 1
				if with_theme == 0:
					rolls.theme = null
				for spawn: WaveSpawn in wave.spawns:
					for n: int in spawn.times:
						var squad: SquadData = rolls.roll_drop(spawn, wave, 0.0)
						threat[with_theme] += EnemyTheme.squad_threat(squad)
						if rolls.theme != null and rolls.theme.has_strangers(squad):
							strangers += 1
		_check(unthemed == 0, "floor %d: %d runs without a theme" % [floor_number, unthemed])
		_check(strangers == 0, "floor %d: %d squads of other factions" % [floor_number, strangers])
		var ratio: float = threat[1] / threat[0]
		_check(ratio > 0.75 and ratio < 1.25, "floor %d: themes change its threat x%.2f" % [floor_number, ratio])
		if wave.has_boss() and wave.boss.theme != &"":
			_check(spawner._rolls.peek_theme(wave.stage, wave).id == wave.boss.theme, "floor %d: theme of its boss" % floor_number)
	_check(rolls.roll_theme(load("res://data/waves/floor_05.tres"), WaveSpawner.TimelineMode.LOOP), "survive floors have a theme")
	_check(not rolls.roll_theme(load("res://data/waves/floor_05.tres"), WaveSpawner.TimelineMode.NONE), "quiet floors do not")
	# A place brings more of its squads.
	var wave: WaveData = load("res://data/waves/floor_06.tres")
	rolls.theme = ThemeCatalog.get_theme(&"creatures")
	var swarms: Array[int] = [0, 0]
	for favored: int in 2:
		if favored == 1:
			spawner.favored_squads = [&"swarm_brood"]
		for n: int in 1500:
			if spawner._rolls.fit_theme(wave.spawns[0].pick_squad(spawner._rng), wave).id == &"swarm_brood":
				swarms[favored] += 1
	_check(swarms[1] > swarms[0] * 1.3, "favored squads come more often (%d, %d)" % [swarms[0], swarms[1]])
	spawner.free()


func _check_card_attacks() -> void:
	var hand := CardHand.new()
	hand.starter_deck = load("res://data/cards/starter_deck.tres")
	hand.auto_start = false
	root.add_child(hand)
	hand.hand_size = 4
	var ship := Node2D.new()
	root.add_child(ship)
	var jammer_data: EnemyData = load("res://data/enemies/jammer.tres")
	var siphon_data: EnemyData = load("res://data/enemies/siphon.tres")
	_check(jammer_data.jams_cards() and not jammer_data.drains_energy(), "jammer data")
	_check(siphon_data.drains_energy() and not siphon_data.jams_cards(), "siphon data")
	await process_frame
	hand.start_floor()
	hand.add_energy(5.0)
	var before: float = hand.energy
	var scene: PackedScene = load("res://entities/enemies/enemy.tscn")
	var siphon: Enemy = scene.instantiate()
	root.add_child(siphon)
	await process_frame
	siphon.global_position = Vector2(50, 0)
	siphon.activate(siphon_data, ship, Vector2(50, 0))
	siphon._tick_card_attacks(1.0)
	_check(hand.energy < before, "siphon drained no energy")
	var jammer: Enemy = scene.instantiate()
	root.add_child(jammer)
	await process_frame
	jammer.global_position = Vector2(100, 0)
	jammer.activate(jammer_data, ship, Vector2(100, 0))
	jammer._jam_timer = 0.0
	jammer._tick_card_attacks(0.1)
	var jammed: int = 0
	for slot: int in hand.hand_size:
		if hand.is_slot_jammed(slot):
			jammed += 1
	_check(jammed == 1, "jammer should lock exactly one card, locked %d" % jammed)
	siphon.free()
	jammer.free()
	ship.free()
	hand.free()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: ", message)
