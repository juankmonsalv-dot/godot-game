extends SceneTree
## Automatic checks for the combat cards of issue #71: the new stats
## (acceleration, range, bullet size), intangibility, the 5 cards that came
## from items and the 6 rare cards that lend an item effect for a while.
## Time is advanced by calling _process() by hand, so it is exact.
## Run: godot --headless --path game -s res://tests/cards/combat_cards_test.gd
## Exits with code 1 if any check fails.

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const CARD_DIR: String = "res://data/cards/"
const NEW_CARDS: Array[StringName] = [&"maneuver", &"rail_coil", &"heavy_slug", &"phase_shift", &"ballast",
		&"prism_burst", &"borrowed_beam", &"swarm", &"emergency_shield", &"power_surge", &"heat_flare"]
const RARE_CARDS: Array[StringName] = [&"prism_burst", &"borrowed_beam", &"swarm", &"emergency_shield",
		&"power_surge", &"heat_flare"]

var _failures: int = 0
var _world: Node2D
var _player: Player
var _hand: CardHand


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	_test_maneuver()
	_test_rail_coil_and_ballast()
	_test_ballast_once_per_floor()
	_test_heavy_slug()
	await _test_phase_shift()
	_test_prism_burst()
	await _test_borrowed_beam()
	await _test_borrowed_beam_keeps_owned_laser()
	await _test_swarm()
	await _test_emergency_shield()
	_test_power_surge_and_heat_flare()
	print("Combat cards: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _load(id: StringName) -> CardData:
	return load(CARD_DIR + String(id) + ".tres") as CardData


## Fresh player and hand; `card` fills every slot. Energy is full and does not regen.
func _setup(card: CardData) -> void:
	if _world != null:
		# Out of the tree at once: the hand finds the ship through the "player" group.
		root.remove_child(_world)
		_world.free()
	_world = Node2D.new()
	root.add_child(_world)
	_player = PLAYER_SCENE.instantiate()
	_world.add_child(_player)
	_hand = CardHand.new()
	_hand.auto_start = false
	_hand.rng_seed = 3
	_hand.draw_delay = 0.0
	_hand.collection = [card, card, card, card]
	_hand.max_energy = 9.0
	_hand.starting_energy = 9.0
	_hand.seconds_per_energy = 0.0
	_world.add_child(_hand)
	_hand.start_floor()


## Advances the hand, its buffs and the ship by `seconds`.
func _advance(seconds: float) -> void:
	_hand._process(seconds)
	_hand.get_buffs()._process(seconds)


func _test_catalog() -> void:
	var pool: CardPool = load(CARD_DIR + "reward_pool.tres") as CardPool
	_check(pool.cards.size() == 25, "reward pool has 25 cards (%d)" % pool.cards.size())
	for id: StringName in NEW_CARDS:
		var card: CardData = _load(id)
		_check(card != null and pool.cards.has(card), "%s exists and is in the reward pool" % id)
	for id: StringName in RARE_CARDS:
		var card: CardData = _load(id)
		_check(card.cost == 3 and card.uses == 1 and card.rarity == CardData.Rarity.RARE,
				"%s: rare, cost 3, one use" % id)
	var spec: Dictionary = {&"maneuver": [0, 3], &"rail_coil": [2, 1], &"heavy_slug": [1, 2],
			&"phase_shift": [1, 2], &"ballast": [0, 1]}
	for id: StringName in spec:
		var card: CardData = _load(id)
		_check(card.cost == spec[id][0] and card.uses == spec[id][1],
				"%s: cost %d, %d uses" % [id, spec[id][0], spec[id][1]])


func _test_maneuver() -> void:
	_setup(_load(&"maneuver"))
	var accel: float = _player.acceleration
	var speed: float = _player.move_speed
	_check(_hand.play_slot(0), "Maniobra plays")
	_check(is_equal_approx(_player.acceleration, accel * 1.6), "+60 % acceleration")
	_check(is_equal_approx(_player.move_speed, speed * 1.2), "+20 % move speed")
	_advance(3.9)
	_check(is_equal_approx(_player.acceleration, accel * 1.6), "still on at 3.9 s")
	_advance(0.2)
	_check(is_equal_approx(_player.acceleration, accel) and is_equal_approx(_player.move_speed, speed),
			"back to normal after 4 s")
	_check(_hand.get_active_effects().is_empty(), "the active effect ended too")


func _test_rail_coil_and_ballast() -> void:
	_setup(_load(&"rail_coil"))
	var stats: ProjectileStats = _player.get_projectile_stats()
	_hand.play_slot(0)
	var after: ProjectileStats = _player.get_projectile_stats()
	_check(is_equal_approx(after.speed, stats.speed * 1.5), "Bobina de riel: +50 % bullet speed")
	_check(is_equal_approx(after.lifetime, stats.lifetime * 1.4), "Bobina de riel: +40 % range (lifetime)")
	_advance(60.0)
	_check(is_equal_approx(_player.get_projectile_stats().speed, stats.speed * 1.5), "lasts the whole floor")
	_hand.end_floor()
	_check(is_equal_approx(_player.projectile_speed, stats.speed)
			and is_equal_approx(_player.projectile_lifetime, stats.lifetime), "ends with the floor")

	_setup(_load(&"ballast"))
	var damage: float = _player.damage
	var speed: float = _player.move_speed
	_hand.play_slot(0)
	_check(is_equal_approx(_player.damage, damage + 30.0) and is_equal_approx(_player.move_speed, speed * 0.8),
			"Lastre: +30 damage, -20 % move speed")
	_hand.end_floor()
	_check(is_equal_approx(_player.damage, damage) and is_equal_approx(_player.move_speed, speed),
			"Lastre ends with the floor")


## One copy of Lastre counts once per floor, however many times the deck is reshuffled.
func _test_ballast_once_per_floor() -> void:
	var ballast: CardData = _load(&"ballast")
	var filler: CardData = _load(&"emergency_boost")
	_setup(filler)
	_hand.collection = [ballast, filler, filler, filler, filler]
	_hand.start_floor()
	var damage: float = _player.damage
	var plays: Array[int] = [0]
	_hand.card_played.connect(func(card: CardData, _slot: int) -> void:
		if card == ballast:
			plays[0] += 1)
	_play_everything(10)
	_check(plays[0] == 1, "one Lastre is played once per floor (got %d)" % plays[0])
	_check(is_equal_approx(_player.damage, damage + 30.0), "its +30 damage does not stack with itself")
	_check(not _hand.deck.draw_pile.has(ballast) and not _hand.deck.discard_pile.has(ballast)
			and _hand.collection.count(ballast) == 1, "it leaves the piles but stays in the collection")
	_check(not _hand.hand.has(null), "the other cards keep filling the hand")
	_hand.end_floor()
	_hand.start_floor()
	_play_everything(10)
	_check(plays[0] == 2, "it is back on the next floor")
	_hand.end_floor()
	_hand.collection.append(ballast)
	_hand.start_floor()
	plays[0] = 0
	_play_everything(10)
	_check(plays[0] == 2, "two copies in the deck still count twice")


func _play_everything(rounds: int) -> void:
	for i: int in rounds:
		for slot: int in _hand.hand_size:
			_hand.play_slot(slot)


func _test_heavy_slug() -> void:
	_setup(_load(&"heavy_slug"))
	_check(is_equal_approx(_player.get_projectile_stats().size, 1.0), "bullets start at size 1")
	_hand.play_slot(0)
	_check(is_equal_approx(_player.get_projectile_stats().size, 2.0), "Bala gruesa: bullets twice as big")
	_check(is_equal_approx(_player.get_projectile_stats().get_radius(), ProjectileStats.BASE_RADIUS * 2.0),
			"and so is their hit radius")
	_advance(6.01)
	_check(is_equal_approx(_player.get_projectile_stats().size, 1.0), "normal size after 6 s")


func _test_phase_shift() -> void:
	_setup(_load(&"phase_shift"))
	var layer: int = _player.collision_layer
	var hp: int = _player.hp
	_hand.play_slot(0)
	_check(_player.is_intangible() and _player.collision_layer == 0, "Fase: intangible, out of its physics layer")
	_player.take_damage(2)
	_check(_player.hp == hp, "no damage while intangible")
	await physics_frame
	_player._physics_process(1.0)
	_check(_player.is_intangible(), "still intangible at 1 s")
	_player._physics_process(0.25)
	_check(not _player.is_intangible() and _player.collision_layer == layer, "solid again after 1.2 s")
	_player.take_damage(1)
	_check(_player.hp == hp - 1, "hits land again")


func _test_prism_burst() -> void:
	_setup(_load(&"prism_burst"))
	_hand.play_slot(0)
	var stats: ProjectileStats = _player.get_projectile_stats()
	_check(stats.count == 3 and is_equal_approx(stats.spread_degrees, 12.0), "Prisma momentáneo: 3 bullets in a fan")
	_check(_player.get_volley(stats).size() == 3, "the volley has 3 bullets")
	_advance(6.01)
	_check(_player.get_projectile_stats().count == 1 and _player.projectile_modifiers.is_empty(),
			"1 bullet again after 6 s")


func _lasers() -> int:
	var count: int = 0
	for child: Node in _player.get_children():
		if child is LaserBeam and not child.is_queued_for_deletion():
			count += 1
	return count


func _test_borrowed_beam() -> void:
	_setup(_load(&"borrowed_beam"))
	_hand.play_slot(0)
	_check(_lasers() == 1 and not _player.bullet_weapon_enabled, "Rayo prestado: laser on, bullets off")
	_advance(4.01)
	await process_frame
	_check(_lasers() == 0 and _player.bullet_weapon_enabled, "laser gone and bullets back after 4 s")


func _test_borrowed_beam_keeps_owned_laser() -> void:
	_setup(_load(&"borrowed_beam"))
	_player.add_child((load("res://entities/player/weapons/laser_beam.tscn") as PackedScene).instantiate())
	_hand.play_slot(0)
	_advance(4.01)
	await process_frame
	_check(_lasers() == 1 and not _player.bullet_weapon_enabled,
			"with the Láser continuo item, its laser stays when the card ends")


func _test_swarm() -> void:
	_setup(_load(&"swarm"))
	_hand.play_slot(0)
	var drones: Array[Node] = _player.get_children().filter(func(n: Node) -> bool: return n is OrbitDrones)
	_check(drones.size() == 1, "Enjambre: drones orbit the ship")
	_advance(8.01)
	await process_frame
	drones = _player.get_children().filter(func(n: Node) -> bool: return n is OrbitDrones)
	_check(drones.is_empty(), "drones gone after 8 s")


func _test_emergency_shield() -> void:
	_setup(_load(&"emergency_shield"))
	var hp: int = _player.hp
	_hand.play_slot(0)
	await process_frame
	_check(_player.damage_filters.size() == 1, "Escudo de emergencia: a damage filter on the ship")
	_player.take_damage(2)
	_check(_player.hp == hp, "the next hit is blocked")
	_player._invulnerable_left = 0.0
	await process_frame
	_player.take_damage(1)
	_check(_player.hp == hp - 1 and _player.damage_filters.is_empty(), "only one hit, then it is gone")
	# An unused shield ends with the floor.
	_hand.play_slot(1)
	await process_frame
	_check(_player.damage_filters.size() == 1, "second shield up")
	_hand.end_floor()
	await process_frame
	_check(_player.damage_filters.is_empty(), "an unused shield ends with the floor")


func _test_power_surge_and_heat_flare() -> void:
	_setup(_load(&"power_surge"))
	_hand.play_slot(0)
	_check(_player.get_projectile_stats().chain_jumps == 2, "Sobretensión: hits jump to 2 enemies")
	_advance(5.01)
	_check(_player.get_projectile_stats().chain_jumps == 0, "no jumps after 5 s")

	_setup(_load(&"heat_flare"))
	_hand.play_slot(0)
	_check(_player.get_projectile_stats().homing_turn_rate > 0.0, "Bengala térmica: homing bullets")
	_advance(6.01)
	_check(is_zero_approx(_player.get_projectile_stats().homing_turn_rate), "straight bullets after 6 s")
