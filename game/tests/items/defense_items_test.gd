extends SceneTree
## Automatic checks for the defense and card-synergy items (ItemEffect):
## energy shield, last spark, nanobots, phase, extra battery, echo, recycler.
## Floor and kill events are emitted by hand on a real WaveSpawner.
## Run: godot --headless --path game -s res://tests/items/defense_items_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const CHASER: EnemyData = preload("res://data/enemies/chaser.tres")
const ENERGY_SHIELD: ItemData = preload("res://data/items/energy_shield.tres")
const LAST_SPARK: ItemData = preload("res://data/items/last_spark.tres")
const NANOBOTS: ItemData = preload("res://data/items/nanobots.tres")
const PHASE_DRIVE: ItemData = preload("res://data/items/phase_drive.tres")
const EXTRA_BATTERY: ItemData = preload("res://data/items/extra_battery.tres")
const ECHO: ItemData = preload("res://data/items/echo.tres")
const RECYCLER: ItemData = preload("res://data/items/recycler.tres")

var _failures: int = 0


class Setup:
	var world: Node2D
	var player: Player
	var hand: CardHand
	var spawner: WaveSpawner
	var inventory: ItemInventory


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_energy_shield()
	_test_shield_state_is_per_run()
	_test_last_spark()
	_test_shield_before_spark()
	_test_nanobots()
	_test_phase()
	_test_extra_battery()
	_test_echo()
	_test_recycler()
	print("Defense items: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _setup(cards: Array[CardData] = []) -> Setup:
	var s := Setup.new()
	s.world = Node2D.new()
	root.add_child(s.world)
	current_scene = s.world
	s.player = PLAYER_SCENE.instantiate()
	s.player.invulnerability_time = 0.0
	s.world.add_child(s.player)
	s.spawner = WaveSpawner.new()
	s.world.add_child(s.spawner)
	s.hand = CardHand.new()
	s.hand.auto_start = false
	s.hand.rng_seed = 3
	s.hand.draw_delay = 0.0  # these tests play the same slot several times in a row
	s.hand.collection = cards
	s.world.add_child(s.hand)
	s.inventory = ItemInventory.new()
	s.inventory.player = s.player
	s.inventory.card_hand = s.hand
	s.inventory.spawner = s.spawner
	s.world.add_child(s.inventory)
	return s


func _teardown(s: Setup) -> void:
	s.world.free()


func _test_energy_shield() -> void:
	var s: Setup = _setup()
	var blocked: Array[int] = []
	s.player.damage_blocked.connect(func(amount: int) -> void: blocked.append(amount))
	s.inventory.add_item(ENERGY_SHIELD)
	var hp: int = s.player.hp
	s.player.take_damage(2)
	_check(s.player.hp == hp and blocked == [2], "shield blocks the first hit")
	s.player.take_damage(1)
	_check(s.player.hp == hp - 1, "only one hit per floor")
	s.spawner.wave_started.emit(null)
	s.player.take_damage(1)
	_check(s.player.hp == hp - 1, "recharges when the next wave starts")
	s.player.invulnerability_time = 0.5
	s.spawner.wave_started.emit(null)
	s.player.take_damage(1)
	s.player.take_damage(1)
	_check(s.player.hp == hp - 1, "a blocked hit still gives invulnerability")
	_teardown(s)


func _test_shield_state_is_per_run() -> void:
	var a: Setup = _setup()
	a.inventory.add_item(ENERGY_SHIELD)
	a.player.take_damage(1)
	var b: Setup = _setup()
	b.inventory.add_item(ENERGY_SHIELD)
	var hp: int = b.player.hp
	b.player.take_damage(1)
	_check(b.player.hp == hp, "charges live in the run, not in the shared .tres")
	_teardown(a)
	_teardown(b)


func _test_last_spark() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(LAST_SPARK)
	s.player.take_damage(s.player.hp - 2)
	s.player.take_damage(99)
	_check(not s.player.is_dead and s.player.hp == 1, "a lethal hit leaves 1 HP")
	s.player.take_damage(1)
	_check(s.player.is_dead, "only once per run")
	_teardown(s)
	var t: Setup = _setup()
	t.inventory.add_item(LAST_SPARK)
	t.player.take_damage(t.player.hp - 1)
	t.player.take_damage(1)
	_check(not t.player.is_dead and t.player.hp == 1, "at 1 HP the lethal hit is blocked")
	_teardown(t)


func _test_shield_before_spark() -> void:
	# Spark picked first on purpose: pickup order must not matter.
	var s: Setup = _setup()
	s.inventory.add_item(LAST_SPARK)
	s.player.take_damage(s.player.hp - 1)
	s.inventory.add_item(ENERGY_SHIELD)
	s.player.take_damage(99)
	var spark: LastSparkNode = null
	for child: Node in s.inventory.get_children():
		if child is LastSparkNode:
			spark = child
	_check(s.player.hp == 1 and spark != null and not spark.is_used, "shield spent before the spark, whatever the pickup order")
	s.player.take_damage(99)
	_check(not s.player.is_dead and spark.is_used, "then the spark saves the ship")
	_teardown(s)


func _test_nanobots() -> void:
	var s: Setup = _setup()
	s.inventory.add_item(NANOBOTS)
	s.player.take_damage(2)
	var hp: int = s.player.hp
	s.spawner.wave_cleared.emit(null)
	_check(s.player.hp == hp + 1, "heals 1 when the floor is cleared")
	s.player.heal(99)
	s.spawner.wave_cleared.emit(null)
	_check(s.player.hp == s.player.max_hp, "never above max HP")
	_teardown(s)


func _test_phase() -> void:
	var s: Setup = _setup()
	s.player.invulnerability_time = 0.5
	s.inventory.add_item(PHASE_DRIVE)
	_check(is_equal_approx(s.player.invulnerability_time, 1.0), "invulnerability after a hit: 0.5 s -> 1 s")
	_teardown(s)


func _test_extra_battery() -> void:
	var s: Setup = _setup()
	var seen: Array[float] = []
	s.hand.energy_changed.connect(func(_e: float, max_e: float) -> void: seen.append(max_e))
	var before: float = s.hand.max_energy
	s.inventory.add_item(EXTRA_BATTERY)
	_check(is_equal_approx(s.hand.max_energy, before + 1.0) and not seen.is_empty() and is_equal_approx(seen[-1], before + 1.0),
		"+1 max energy (%.0f -> %.0f) and the HUD hears it" % [before, s.hand.max_energy])
	_teardown(s)


func _test_echo() -> void:
	var card := CardData.new()
	card.id = &"test_damage"
	card.display_name = "Prueba"
	card.cost = 0
	var buff := StatBuffEffect.new()
	buff.stat = &"damage"
	buff.flat = 1.0
	buff.duration = 0.0
	card.effects = [buff]
	var cards: Array[CardData] = [card, card, card, card, card, card, card]
	var s: Setup = _setup(cards)
	s.inventory.add_item(ECHO)
	s.hand.start_floor()
	var base: float = s.player.damage
	for i: int in 3:
		s.hand.play_slot(0)
	_check(s.player.damage == base + 4, "3 cards played = 4 effects (damage %d -> %d)" % [base, s.player.damage])
	for i: int in 3:
		s.hand.play_slot(0)
	_check(s.player.damage == base + 8, "echoes do not count toward the next echo")
	_teardown(s)


func _test_recycler() -> void:
	var s: Setup = _setup()
	var sure := RECYCLER.duplicate(true) as ItemData
	(sure.effects[0] as KillEnergyEffect).chance = 1.0
	s.inventory.add_item(sure)
	s.hand.start_floor()
	var energy: float = s.hand.energy
	s.spawner.enemy_died.emit(CHASER, Vector2.ZERO, false)
	_check(is_equal_approx(s.hand.energy, energy), "no energy if the enemy was not killed by the ship")
	s.spawner.enemy_died.emit(CHASER, Vector2.ZERO, true)
	_check(is_equal_approx(s.hand.energy, energy + 1.0), "kill gives +1 energy (chance 100 %)")
	_check(is_equal_approx((RECYCLER.effects[0] as KillEnergyEffect).chance, 0.12), "catalog recycler: 12 % chance")
	_teardown(s)
