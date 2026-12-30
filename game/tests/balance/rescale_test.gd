extends SceneTree
## Hull ×60 and damage ×10 (docs/decisions/0004-hull-300-damage-30.md): the
## block rules that keep the old balance, and the upgrade of old saves.
##     godot --headless --path game -s res://tests/balance/rescale_test.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_blocks()
	await _test_shield()
	_test_old_saves()
	print("Rescale: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_blocks() -> void:
	for old_hit: int in [1, 2, 3]:
		for step: int in 60:
			var scale: float = 0.5 + 0.05 * step
			var old: int = maxi(1, roundi(old_hit * scale))
			var now: int = maxi(Balance.HULL_UNIT, Balance.round_hull(float(old_hit * Balance.HULL_UNIT) * scale))
			_check(now == old * Balance.HULL_UNIT, "a hit of %d x%.2f was %d and is %d" % [old_hit, scale, old, now])
	for old_hull: int in range(1, 13):
		for part: float in [0.25, 0.5, 0.3]:
			var old: int = ceili(old_hull * part)
			_check(Balance.ceil_hull(old_hull * Balance.HULL_UNIT * part) == old * Balance.HULL_UNIT,
					"repairing %.2f of %d blocks" % [part, old_hull])


## Two cells: one hit takes one, and it comes back whole.
func _test_shield() -> void:
	var player: Player = (load("res://entities/player/player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	await process_frame
	player.max_shield = 2 * Balance.HULL_UNIT
	var shield: PlayerShield = player.get_shield()
	player.take_damage(Balance.HULL_UNIT)
	_check(shield.points == Balance.HULL_UNIT and player.hp == player.max_hp, "one cell takes one hit")
	shield._wait = 0.0
	shield._physics_process(PlayerShield.POINT_TIME + 0.01)
	_check(shield.points == 2 * Balance.HULL_UNIT, "a cell comes back whole in POINT_TIME")
	player.free()


func _test_old_saves() -> void:
	var data: Dictionary = {
		"version": 1,
		"stats": {"best_damage_fighter": 1000, "best_best_hit_fighter": 30, "best_score_fighter": 5000, "best_floor_fighter": 9},
		"echoes": [{"ship_id": "fighter", "hull": 5, "shield": 1, "damage": 6.5}],
	}
	ProfileRescale.to_v2(data)
	var stats: Dictionary = data["stats"]
	_check(stats["best_damage_fighter"] == 10000 and stats["best_best_hit_fighter"] == 300, "best damage and best hit x10")
	_check(stats["best_score_fighter"] == 5000 and stats["best_floor_fighter"] == 9, "score and floor stay")
	var echo: Dictionary = data["echoes"][0]
	_check(echo["hull"] == 300 and echo["shield"] == 60 and is_equal_approx(echo["damage"], 65.0), "the Echo keeps its strength")
	ProfileRescale.to_v2({})


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL " + what)
