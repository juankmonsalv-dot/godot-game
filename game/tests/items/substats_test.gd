extends SceneTree
## Niche substats (docs/design/substats.md): the items and the Sobrepresión
## card change their stat, item cards get the amber line, blasts grow with
## the radius multiplier and card durations stretch.
## Run: godot --headless --path game -s res://tests/items/substats_test.gd

const PLAYER_SCENE: PackedScene = preload("res://entities/player/player.tscn")
const OVERPRESSURE: CardData = preload("res://data/cards/overpressure.tres")
const ITEM_IDS: Array[StringName] = [&"hollow_charge", &"short_fuse", &"kinetic_ram", &"loop_tape", &"phase_damper"]

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var pool_items: Array[ItemData] = (load("res://data/items/item_pool.tres") as ItemPool).items
	var items: Array[ItemData] = []
	for id: StringName in ITEM_IDS:
		var item: ItemData = load("res://data/items/%s.tres" % id) as ItemData
		items.append(item)
		_check(pool_items.has(item), "%s is in the pool" % id)
		_check(ItemIconDesigns.has_design(id), "%s has its own icon" % id)
		_check(SubstatSheet.describe_item(item) != "", "%s shows a substat line" % id)
	var line: String = SubstatSheet.describe_item(items[0])
	_check(line == "+35\u00a0% radio de explosión", "hollow charge line reads '%s'" % line)
	var fuse: String = SubstatSheet.describe_item(items[1])
	_check(fuse == "+25\u00a0% reacción en cadena", "short fuse line reads '%s'" % fuse)
	var damper: String = SubstatSheet.describe_item(items[4])
	_check(damper == "+0,4\u00a0s de invulnerabilidad", "phase damper line reads '%s'" % damper)
	var magnet: String = SubstatSheet.describe_item(load("res://data/items/small_magnet.tres") as ItemData)
	_check(magnet == "+30\u00a0% radio de recogida", "small magnet line reads '%s'" % magnet)

	var world := Node2D.new()
	root.add_child(world)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	world.add_child(player)
	await process_frame
	_check(SubstatSheet.describe_ship(player, null).is_empty(), "a plain ship lists no substats")
	for item: ItemData in items:
		item.apply_to(player)
	_check(is_equal_approx(player.blast_radius_multiplier, 1.35), "blast radius x1.35")
	_check(is_equal_approx(player.chain_reaction_chance, 0.25), "chain reaction 25 %")
	_check(player.knockback > 0.0, "knockback above 0")
	_check(is_equal_approx(player.card_duration_multiplier, 1.3), "card duration x1.3")
	_check(is_equal_approx(player.invulnerability_time, 0.9), "invulnerability 0.9 s")
	var sheet: PackedStringArray = SubstatSheet.describe_ship(player, null)
	_check(sheet.size() == 5, "ship sheet lists 5 substats (%s)" % [sheet])
	_check(sheet.has("Radio de explosión: 135\u00a0%"), "sheet shows the blast radius")
	_check(player.get_projectile_stats().knockback > 0.0, "bullets carry the knockback")

	# Blasts grow with the multiplier: the ring is the visible radius.
	Shockwave.blast(null, world, Vector2.ZERO, 100.0, 0, false, Color.WHITE)
	var ring: Shockwave = null
	for child: Node in world.get_children():
		if child is Shockwave:
			ring = child
	_check(ring != null and is_equal_approx(ring.radius, 135.0), "blast ring grows to 135 px")

	# Card durations stretch; Sobrepresión adds +60 % blast radius.
	var buffs := StatBuffs.new()
	world.add_child(buffs)
	buffs.duration_multiplier = player.card_duration_multiplier
	_check(is_equal_approx(buffs.scaled_duration(10.0), 13.0), "10 s card effect lasts 13 s")
	_check(is_equal_approx(buffs.scaled_duration(-1.0), -1.0), "floor-long effects stay floor-long")
	OVERPRESSURE.play(player, buffs)
	_check(is_equal_approx(player.blast_radius_multiplier, 1.95), "Sobrepresión adds +60 % (%.2f)" % player.blast_radius_multiplier)
	buffs.clear()
	_check(is_equal_approx(player.blast_radius_multiplier, 1.35), "Sobrepresión wears off")
	world.queue_free()
	await process_frame
	print("substats_test: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL " + label)
