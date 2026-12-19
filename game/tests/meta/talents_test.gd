extends SceneTree
## Ship talent trees: every ship has 3 branches x 3 tiers, nodes are bought in
## order with cores, the reset refunds them, and the owned nodes change a copy
## of the ship (stats, weapon variant, ability) without touching the catalog.
## Run: godot --headless --path game -s res://tests/meta/talents_test.gd

const PROFILE_SCRIPT: String = "res://autoload/profile.gd"
const SHIPS_PATH: String = "res://data/ships/ship_catalog.tres"
const TEST_PATH: String = "user://talents_test.json"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean()
	_test_catalog()
	_test_buy_and_reset()
	_test_apply()
	await _test_screen()
	_clean()
	if _failures == 0:
		print("talents_test: OK")
	quit(1 if _failures > 0 else 0)


func _ships() -> Array:
	return (load(SHIPS_PATH) as Resource).get(&"ships")


func _test_catalog() -> void:
	for ship: Variant in _ships():
		_check(ship.talents.size() == 9, "%s has 9 talents" % ship.id)
		var ids: Dictionary = {}
		for branch: int in 3:
			for tier: int in range(1, 4):
				var node: Variant = ShipTalents.get_tier_node(ship, branch, tier)
				_check(node != null, "%s has branch %d tier %d" % [ship.id, branch, tier])
				if node != null:
					_check(not ids.has(node.id), "%s talent ids are unique" % ship.id)
					ids[node.id] = true
					_check(node.cost > 0 and not node.display_name.is_empty(), "%s %s has cost and name" % [ship.id, node.id])


func _test_buy_and_reset() -> void:
	var profile: Node = _new_profile()
	var ship: Variant = _ships()[0]
	var first: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.HULL, 1)
	var second: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.HULL, 2)
	_check(not ShipTalents.buy(profile, ship, first), "no cores, no node")
	profile.add_cores(first.cost + second.cost)
	_check(not ShipTalents.can_buy(profile, ship, second), "tier 2 needs tier 1")
	_check(ShipTalents.buy(profile, ship, first), "buys tier 1")
	_check(ShipTalents.is_owned(profile, ship, first), "tier 1 owned")
	_check(not ShipTalents.buy(profile, ship, first), "a node is bought once")
	_check(ShipTalents.buy(profile, ship, second), "then tier 2")
	_check(profile.get_cores() == 0, "cores spent")
	_check(ShipTalents.get_spent(profile, ship) == first.cost + second.cost, "spent counted")
	var other: Variant = _ships()[1]
	_check(ShipTalents.get_owned(profile, other).is_empty(), "trees are per ship")
	var refund: int = ShipTalents.reset(profile, ship)
	_check(refund == first.cost + second.cost and profile.get_cores() == refund, "reset refunds everything")
	_check(ShipTalents.get_owned(profile, ship).is_empty(), "reset clears the tree")
	profile.queue_free()


func _test_apply() -> void:
	for ship: Variant in _ships():
		var base_hp: int = ship.max_hp
		var base_cooldown: float = ship.ability.cooldown
		var full: Array[TalentNode] = []
		for node: Variant in ship.talents:
			full.append(node)
		var talented: Variant = ShipTalents.apply_to_ship(ship, full)
		_check(talented != ship, "%s: a copy" % ship.id)
		_check(talented.invulnerability_time > ship.invulnerability_time, "%s: longer invulnerability" % ship.id)
		_check(ship.max_hp == base_hp and ship.ability.cooldown == base_cooldown, "%s: catalog untouched" % ship.id)
		_check(ShipTalents.get_start_money(full) == 40, "%s: start money" % ship.id)
		_check(talented.ability != ship.ability, "%s: own ability copy" % ship.id)
	var fighter: Variant = _find(&"fighter")
	var dash: Array[TalentNode] = [ShipTalents.get_tier_node(fighter, TalentNode.Branch.HULL, 3)]
	_check(is_equal_approx(ShipTalents.apply_to_ship(fighter, dash).ability.intangible_seconds,
			fighter.ability.intangible_seconds + 0.15), "dash lasts longer")
	var crystal: Variant = _find(&"crystal")
	var phase: Array[TalentNode] = [ShipTalents.get_tier_node(crystal, TalentNode.Branch.LOGISTICS, 3)]
	var copy: Variant = ShipTalents.apply_to_ship(crystal, phase)
	_check(is_equal_approx(copy.ability.effects[0].seconds, crystal.ability.effects[0].seconds + 0.3),
			"phase card effect lasts longer")
	_check(copy.ability.effects[0] != crystal.ability.effects[0], "effects copied")
	var prism: Array[TalentNode] = [ShipTalents.get_tier_node(crystal, TalentNode.Branch.ARSENAL, 3)]
	_check(ShipTalents.apply_to_ship(crystal, prism).projectile_modifiers.size()
			== crystal.projectile_modifiers.size() + 1, "weapon variant adds a modifier")


func _test_screen() -> void:
	_clean()
	var profile: Node = _new_profile()
	var ship: Variant = _find(&"tank")
	profile.add_cores(30)
	var screen := TalentTreeScreen.new()
	root.add_child(screen)
	screen.open(ship, profile)
	await process_frame
	var first: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.ARSENAL, 1)
	var second: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.ARSENAL, 2)
	var third: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.ARSENAL, 3)
	_check(not screen.get_node_button(first).disabled, "screen: tier 1 buyable")
	_check(screen.get_node_button(second).disabled, "screen: tier 2 waits for tier 1")
	screen.get_node_button(first).emit_signal(&"pressed")
	_check(ShipTalents.is_owned(profile, ship, first), "screen: click buys")
	_check(not screen.get_node_button(second).disabled, "screen: tier 2 opens")
	screen.get_node_button(second).emit_signal(&"pressed")
	_check(screen.get_node_button(third).disabled, "screen: not enough cores for tier 3")
	var refund: int = screen.reset_tree()
	_check(refund == first.cost + second.cost and profile.get_cores() == 30, "screen: reset refunds (%d, %d)" % [refund, profile.get_cores()])
	var closed: Array[bool] = [false]
	screen.closed.connect(func() -> void: closed[0] = true)
	screen.close()
	_check(closed[0], "screen: closes")
	await process_frame
	profile.queue_free()
	# Ship selection: one tree button per ship, opens the tree.
	var select: Control = (load("res://ui/menus/ship_select/ship_select.tscn") as PackedScene).instantiate()
	root.add_child(select)
	await process_frame
	var trees: Array = select.call(&"get_tree_buttons")
	_check(trees.size() == _ships().size(), "ship select: a tree button per ship")
	_check(select.call(&"get_ship_buttons").size() == _ships().size(), "ship select: ship buttons kept")
	var tree: Variant = select.call(&"open_tree", _ships()[0])
	_check(tree is TalentTreeScreen and tree.is_inside_tree(), "ship select: opens the tree")
	tree.close()
	await process_frame
	select.queue_free()
	await process_frame


func _find(id: StringName) -> Variant:
	for ship: Variant in _ships():
		if ship.id == id:
			return ship
	return null


func _new_profile() -> Node:
	var profile: Node = (load(PROFILE_SCRIPT) as GDScript).new()
	profile.file_path = TEST_PATH
	profile.catalog = MilestoneCatalog.new()
	profile.show_notices = false
	root.add_child(profile)
	return profile


func _clean() -> void:
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("talents_test FAILED: " + label)
