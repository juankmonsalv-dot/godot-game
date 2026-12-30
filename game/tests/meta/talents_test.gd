extends SceneTree
## Ship talent trees (WoW style): every ship has 3 branches of 5 rows, rows
## open with the cores spent in the branch, ranks are bought with cores up to
## ShipTalents.CAP, the reset and the old tree refund them, and the owned ranks
## change a copy of the ship (stats, weapon variant, ability) without touching
## the catalog.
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
	_test_choice_and_refund()
	_test_apply()
	await _test_effects()
	await _test_screen()
	_clean()
	if _failures == 0:
		print("talents_test: OK")
	quit(1 if _failures > 0 else 0)


func _ships() -> Array:
	return (load(SHIPS_PATH) as Resource).get(&"ships")


func _test_catalog() -> void:
	for ship: Variant in _ships():
		_check(ship.talents.size() == 42, "%s has 42 talents (%d)" % [ship.id, ship.talents.size()])
		var ids: Dictionary = {}
		for node: Variant in ship.talents:
			_check(not ids.has(node.id), "%s talent ids are unique" % ship.id)
			ids[node.id] = true
			_check(node.cost > 0 and not node.display_name.is_empty(), "%s %s has cost and name" % [ship.id, node.id])
			_check(TalentNodeButton.icon_of(node) != null, "%s %s has an icon" % [ship.id, node.id])
		for branch: int in 3:
			var full: int = ShipTalents.get_full_cost(ship, branch)
			_check(full == 112, "%s branch %d costs 112 (%d)" % [ship.id, branch, full])
			var capstone: Array = ShipTalents.get_row(ship, branch, 5)
			_check(capstone.size() == 2 and capstone[0].choice != &"" \
					and capstone[0].choice == capstone[1].choice, "%s branch %d has two capstones to choose from" % [ship.id, branch])
			# Rows 1-4 are enough to open the capstone.
			var below: int = 0
			for tier: int in range(1, 5):
				for node: Variant in ShipTalents.get_row(ship, branch, tier):
					below += node.cost * node.max_rank
			_check(below >= ShipTalents.row_requirement(5), "%s branch %d reaches row 5" % [ship.id, branch])
		_check(ShipTalents.get_full_cost(ship) > ShipTalents.CAP * 2, "%s: tree can't be completed" % ship.id)


func _test_buy_and_reset() -> void:
	var profile: Node = _new_profile()
	var ship: Variant = _ships()[0]
	var first: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.HULL, 1)
	var second: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.HULL, 2)
	_check(first.max_rank == 3, "row 1 node has 3 ranks")
	_check(not ShipTalents.buy(profile, ship, first), "no cores, no rank")
	profile.add_cores(500)
	_check(not ShipTalents.can_buy(profile, ship, second), "row 2 needs 10 in the branch")
	_check(ShipTalents.buy(profile, ship, first) and ShipTalents.get_rank(profile, ship, first) == 1, "buys rank 1")
	_check(ShipTalents.buy(profile, ship, first) and ShipTalents.buy(profile, ship, first), "ranks 2 and 3")
	_check(not ShipTalents.buy(profile, ship, first), "no rank past the max")
	_check(ShipTalents.get_owned(profile, ship).size() == 3, "owned lists one entry per rank")
	var others: Array = ShipTalents.get_row(ship, TalentNode.Branch.HULL, 1)
	ShipTalents.buy(profile, ship, others[1])
	ShipTalents.buy(profile, ship, others[1])
	_check(ShipTalents.get_spent(profile, ship, TalentNode.Branch.HULL) == 10, "10 spent in the branch")
	_check(ShipTalents.can_buy(profile, ship, second), "row 2 opens at 10")
	_check(not ShipTalents.can_buy(profile, ship, ShipTalents.get_tier_node(ship, TalentNode.Branch.HULL, 3)), "row 3 still shut")
	var other: Variant = _ships()[1]
	_check(ShipTalents.get_owned(profile, other).is_empty(), "trees are per ship")
	# Fill up to the cap.
	var guard: int = 0
	while guard < 200:
		guard += 1
		var bought: bool = false
		for node: Variant in ship.talents:
			if ShipTalents.get_owned_rival(profile, ship, node) == null and ShipTalents.buy(profile, ship, node):
				bought = true
				break
		if not bought:
			break
	var spent: int = ShipTalents.get_spent(profile, ship)
	_check(spent <= ShipTalents.CAP and spent > ShipTalents.CAP - 10, "spending stops at the cap (%d)" % spent)
	var cores: int = profile.get_cores()
	var refund: int = ShipTalents.reset(profile, ship)
	_check(refund == spent and profile.get_cores() == cores + spent, "reset refunds everything")
	_check(ShipTalents.get_owned(profile, ship).is_empty(), "reset clears the tree")
	# Old tree unlocks are refunded.
	profile.unlock("talent:%s:hull_1" % ship.id)
	profile.unlock("talent:%s:arsenal_3" % ship.id)
	cores = profile.get_cores()
	_check(ShipTalents.refund_legacy(profile) == 25 and profile.get_cores() == cores + 25, "old tree refunded")
	_check(profile.get_unlocks("talent:").is_empty(), "old unlocks removed")
	profile.queue_free()


## The capstones of a branch exclude each other; ranks come back one by one.
func _test_choice_and_refund() -> void:
	_clean()
	var profile: Node = _new_profile()
	var ship: Variant = _find(&"tank")
	profile.add_cores(100)
	for tier: int in range(1, 5):
		for node: Variant in ShipTalents.get_row(ship, TalentNode.Branch.HULL, tier):
			while ShipTalents.get_spent(profile, ship) < 40 and ShipTalents.buy(profile, ship, node):
				pass
	var row: Array = ShipTalents.get_row(ship, TalentNode.Branch.HULL, 5)
	_check(ShipTalents.buy(profile, ship, row[0]), "buys a capstone")
	var spent: int = ShipTalents.get_spent(profile, ship)
	var cores: int = profile.get_cores()
	_check(ShipTalents.get_owned_rival(profile, ship, row[1]) == row[0], "the other capstone knows its rival")
	_check(ShipTalents.buy(profile, ship, row[1]), "swaps the capstone")
	_check(not ShipTalents.is_owned(profile, ship, row[0]) and ShipTalents.is_owned(profile, ship, row[1]), "only one capstone")
	_check(ShipTalents.get_spent(profile, ship) == spent and profile.get_cores() == cores, "the swap is free")
	var first: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.HULL, 1)
	while ShipTalents.refund_rank(profile, ship, first):
		pass
	var above: int = ShipTalents.get_spent(profile, ship) - row[1].cost
	_check(above >= 40 and above - first.cost < 40, "ranks come back until one holds a row (%d)" % above)
	cores = profile.get_cores()
	_check(ShipTalents.refund_rank(profile, ship, row[1]) and profile.get_cores() == cores + row[1].cost, "a capstone comes back")
	_check(not ShipTalents.refund_rank(profile, ship, row[1]), "nothing left to give back")
	profile.queue_free()


## Talent effects hang from the inventory and are not items.
func _test_effects() -> void:
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	root.add_child(run)
	await process_frame
	var inventory: Variant = run.get_node("ItemInventory")
	var player: Variant = run.get_node("Player")
	var hand: Variant = run.get_node("CardHand")
	var items: int = inventory.items.size()
	var knockback: float = player.knockback
	for ship: Variant in _ships():
		var nodes: Array[TalentNode] = []
		for node: Variant in ship.talents:
			for rank: int in node.max_rank:
				nodes.append(node)
		var children: int = inventory.get_child_count()
		ShipTalents.attach_effects(nodes, inventory)
		_check(inventory.get_child_count() > children, "%s: effects attached" % ship.id)
	_check(inventory.items.size() == items, "effects are not items")
	_check(player.knockback > knockback, "bullets push")
	_check(hand.start_with_full_energy, "floors start with full energy")
	_check(inventory.shop_price_multiplier < 1.0, "cheaper shop")
	player.hp = Balance.HULL_UNIT
	player.max_hp = 5 * Balance.HULL_UNIT
	for child: Node in inventory.get_children():
		if child is FloorHealNode:
			for wave: int in 6:
				(child as FloorHealNode)._on_wave_cleared(null)
			_check(player.hp == Balance.HULL_UNIT, "no repair before the seventh wave")
			(child as FloorHealNode)._on_wave_cleared(null)
			_check(player.hp == 2 * Balance.HULL_UNIT, "repairs on the seventh wave")
			break
	run.queue_free()
	await process_frame


func _test_apply() -> void:
	for ship: Variant in _ships():
		var base_hp: int = ship.max_hp
		var base_cooldown: float = ship.ability.cooldown
		var full: Array[TalentNode] = []
		for node: Variant in ship.talents:
			for rank: int in node.max_rank:
				full.append(node)
		var talented: Variant = ShipTalents.apply_to_ship(ship, full)
		_check(talented != ship, "%s: a copy" % ship.id)
		_check(talented.invulnerability_time > ship.invulnerability_time, "%s: longer invulnerability" % ship.id)
		_check(talented.acceleration > ship.acceleration, "%s: more acceleration" % ship.id)
		_check(ship.max_hp == base_hp and ship.ability.cooldown == base_cooldown, "%s: catalog untouched" % ship.id)
		_check(ShipTalents.get_start_money(full) == 75, "%s: start money" % ship.id)
		_check(talented.ability != ship.ability, "%s: own ability copy" % ship.id)
	_test_attachments()
	var tank: Variant = _find(&"tank")
	var speed: Variant = ShipTalents.get_row(tank, TalentNode.Branch.HULL, 1)[1]
	var two: Array[TalentNode] = [speed, speed]
	_check(is_equal_approx(ShipTalents.apply_to_ship(tank, two).move_speed,
			tank.move_speed * speed.move_speed_multiplier * speed.move_speed_multiplier), "ranks stack")
	var fighter: Variant = _find(&"fighter")
	var dash: Array[TalentNode] = [ShipTalents.get_tier_node(fighter, TalentNode.Branch.HULL, 5)]
	_check(is_equal_approx(ShipTalents.apply_to_ship(fighter, dash).ability.intangible_seconds,
			fighter.ability.intangible_seconds + 0.15), "dash lasts longer")
	var crystal: Variant = _find(&"crystal")
	var phase: Array[TalentNode] = [ShipTalents.get_tier_node(crystal, TalentNode.Branch.LOGISTICS, 5)]
	var copy: Variant = ShipTalents.apply_to_ship(crystal, phase)
	_check(is_equal_approx(copy.ability.effects[0].seconds, crystal.ability.effects[0].seconds + 0.3),
			"phase card effect lasts longer")
	_check(copy.ability.effects[0] != crystal.ability.effects[0], "effects copied")
	var prism: Array[TalentNode] = [ShipTalents.get_tier_node(crystal, TalentNode.Branch.ARSENAL, 5)]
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
	var background: ColorRect = screen.get_node(^"Background") as ColorRect
	_check(background != null and background.color.a >= 1.0, "screen: opaque background")
	var first: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.ARSENAL, 1)
	var second: Variant = ShipTalents.get_tier_node(ship, TalentNode.Branch.ARSENAL, 2)
	_check(not screen.get_node_button(first).disabled, "screen: row 1 buyable")
	_check(screen.get_node_button(second).disabled, "screen: row 2 shut")
	for i: int in 3:
		screen.get_node_button(first).emit_signal(&"pressed")
	_check(ShipTalents.get_rank(profile, ship, first) == 3, "screen: clicks buy ranks")
	_check(screen.get_node_button(first).disabled, "screen: maxed node")
	var row: Array = ShipTalents.get_row(ship, TalentNode.Branch.ARSENAL, 1)
	screen.get_node_button(row[1]).emit_signal(&"pressed")
	screen.get_node_button(row[1]).emit_signal(&"pressed")
	_check(not screen.get_node_button(second).disabled, "screen: row 2 opens")
	var refund: int = screen.reset_tree()
	_check(refund == 10 and profile.get_cores() == 30, "screen: reset refunds (%d, %d)" % [refund, profile.get_cores()])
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


## Every capstone that names a property changes it: on the ability or on the
## scenes hanging from the ship (drones, heat, blood rite).
func _test_attachments() -> void:
	for ship: Variant in _ships():
		for node: Variant in ship.talents:
			var one: Array[TalentNode] = [node]
			var copy: Variant = ShipTalents.apply_to_ship(ship, one)
			if node.ability_property != &"" and not ship.ability is CardEffectsAbility:
				_check(copy.ability.get(node.ability_property) != ship.ability.get(node.ability_property),
						"%s %s changes %s" % [ship.id, node.id, node.ability_property])
			if node.attachment_property == &"":
				continue
			_check(ship.attachment_talents.is_empty(), "%s: catalog keeps its attachments" % ship.id)
			var plain: Node = ship.attachments[0].instantiate()
			var changed: Node = ship.attachments[0].instantiate()
			ShipTalents.tweak_attachment(changed, copy.attachment_talents)
			_check(plain.get(node.attachment_property) != null
					and changed.get(node.attachment_property) != plain.get(node.attachment_property),
					"%s %s changes %s" % [ship.id, node.id, node.attachment_property])
			plain.free()
			changed.free()
