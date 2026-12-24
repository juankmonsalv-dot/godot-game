extends SceneTree
## Enemy themes: catalog loads, weights favor the floor's stage, budget grows,
## squads stay inside the budget, jammer locks a card and siphon drains energy.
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
	_check(ThemeCatalog.budget_for(2, 1) > ThemeCatalog.budget_for(1, 8), "budget grows with stage")
	_check(ThemeCatalog.budget_for(1, 9) > ThemeCatalog.budget_for(1, 1), "budget grows with floor")
	for theme: EnemyTheme in themes:
		for squad: SquadData in theme.squads:
			_check(squad != null and EnemyTheme.squad_threat(squad) > 0, "%s: squad without threat" % theme.id)
		var small: SquadData = ThemeCatalog.pick_squad(theme, 1, rng)
		_check(small == null or EnemyTheme.squad_threat(small) <= 1, "%s: squad over budget" % theme.id)
	await process_frame
	await _check_card_attacks()
	print("enemy_themes_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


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
