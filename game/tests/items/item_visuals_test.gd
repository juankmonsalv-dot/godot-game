extends SceneTree
## Automatic checks for the item visuals: every item has its own icon design,
## icons bake and draw, pickups play their appear / take / dismiss animations
## and free themselves, and the HUD strip shows the items.
## Run: godot --headless --path game -s res://tests/items/item_visuals_test.gd
## Exits with code 1 if any check fails.

const ITEMS_DIR: String = "res://data/items/"
const PICKUP_SCENE: PackedScene = preload("res://entities/items/item_pickup.tscn")
const SWARM_BAIT: ItemData = preload("res://data/items/swarm_bait.tres")
const SPLIT_PRISM: ItemData = preload("res://data/items/split_prism.tres")
const TWIN_BARREL: ItemData = preload("res://data/items/twin_barrel.tres")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_every_item_has_icon()
	_test_icons_bake()
	await _test_pickup_lifecycle()
	await _test_offer_dismisses_others()
	await _test_strip()
	await _test_choice_texts_fit()
	print("Item visuals: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		printerr("  FAIL ", message)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _load_items() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for file: String in DirAccess.get_files_at(ITEMS_DIR):
		var path: String = ITEMS_DIR + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var item: ItemData = load(path) as ItemData
			if item != null:
				items.append(item)
	return items


## With three cards on screen every item's texts end above the "click" hint.
func _test_choice_texts_fit() -> void:
	var holder := Control.new()
	holder.theme = NeonUi.hud_theme()
	root.add_child(holder)
	var over := PackedStringArray()
	for screen: Vector2 in [Vector2(1600, 900), Vector2(1280, 720)]:
		var cards: Array[ItemChoiceCard] = []
		for item: ItemData in _load_items():
			var card := ItemChoiceCard.new()
			holder.add_child(card)
			card.set_item(item, 0)
			card.size = ItemChoiceScreen.get_card_rects(3, screen)[0].size
			cards.append(card)
		await _frames(2)
		for card: ItemChoiceCard in cards:
			if card.get_text_bottom() > card.size.y * ItemChoiceCard.TEXT_BOTTOM:
				over.append("%s@%d" % [card.item.id, int(screen.y)])
			card.free()
	_check(over.is_empty(), "every item's texts fit its choice card %s" % ", ".join(over))
	holder.free()


func _test_every_item_has_icon() -> void:
	var items: Array[ItemData] = _load_items()
	var missing: PackedStringArray = PackedStringArray()
	for item: ItemData in items:
		if not ItemIconDesigns.has_design(ItemIcon.design_of(item)):
			missing.append(String(item.id))
	_check(items.size() >= 67, "the catalog has the 67 items (%d)" % items.size())
	_check(missing.is_empty(), "every item has its own icon design %s" % [missing])
	var flat: PackedStringArray = PackedStringArray()
	for item: ItemData in items:
		if ItemHologram.get_hologram(ItemIcon.design_of(item)) == null:
			flat.append(String(item.id))
	_check(flat.is_empty(), "every item has the hologram of its card %s" % [flat])


func _test_icons_bake() -> void:
	var broken: PackedStringArray = PackedStringArray()
	var unfillable: PackedStringArray = PackedStringArray()
	for item: ItemData in _load_items():
		var icon: ItemIcon = ItemIcon.get_icon(ItemIcon.design_of(item), 24.0)
		if icon.solids.is_empty() and icon.lines.is_empty() and icon.brights.is_empty():
			broken.append(String(item.id))
		for i: int in icon.solids.size():
			if not icon.fillable[i]:
				unfillable.append("%s#%d" % [item.id, i])
	_check(broken.is_empty(), "every icon has something to draw %s" % [broken])
	_check(unfillable.is_empty(), "every icon body can be filled %s" % [unfillable])
	_check(ItemIcon.get_icon(&"twin_barrel", 24.0) == ItemIcon.get_icon(&"twin_barrel", 24.0),
			"icons are cached per design and size")
	_check(not ItemIconDesigns.get_shape(&"no_such_item").solids.is_empty(), "unknown ids get the generic module")


func _test_pickup_lifecycle() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var pickup: ItemPickup = PICKUP_SCENE.instantiate()
	pickup.item = SPLIT_PRISM
	world.add_child(pickup)
	await _frames(2)
	_check(pickup.get_appear_progress() < 1.0, "a legendary item is still appearing after 2 frames")
	await create_timer(ItemPickup.APPEAR_TIME[ItemData.Rarity.LEGENDARY] + 0.1).timeout
	_check(is_equal_approx(pickup.get_appear_progress(), 1.0), "the appear animation ends")
	var taken: Array[ItemPickup] = []
	pickup.collected.connect(func(p: ItemPickup) -> void: taken.append(p))
	pickup.collect()
	pickup.collect()
	_check(taken.size() == 1 and pickup.is_leaving(), "taking it emits once and starts the take animation")
	await create_timer(ItemPickup.TAKE_TIME + 0.15).timeout
	_check(not is_instance_valid(pickup), "a taken pickup frees itself after its animation")
	world.free()


func _test_offer_dismisses_others() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var offer := ItemOffer.new()
	offer.use_cards = false
	world.add_child(offer)
	var items: Array[ItemData] = [SWARM_BAIT, TWIN_BARREL]
	offer.offer(items, Vector2.ZERO)
	var pickups: Array[ItemPickup] = offer.get_pickups()
	await create_timer(ItemPickup.ARM_DELAY + 0.05).timeout
	pickups[0].collect()
	_check(pickups[1].is_leaving() and offer.get_pickups().is_empty(), "the other item switches off at once")
	_check(offer.get_child_count() == 2, "both still finish their animations")
	await create_timer(maxf(ItemPickup.TAKE_TIME, ItemPickup.DISMISS_TIME) + 0.15).timeout
	_check(offer.get_child_count() == 0, "and then they are gone")
	world.free()


func _test_strip() -> void:
	var strip := ItemStrip.new()
	strip.custom_minimum_size = Vector2(ItemStrip.SLOT * 4.0, 0.0)
	root.add_child(strip)
	var items: Array[ItemData] = [SWARM_BAIT, TWIN_BARREL, SPLIT_PRISM]
	strip.set_items(items)
	_check(is_equal_approx(strip.custom_minimum_size.y, ItemStrip.SLOT), "3 items fit in one row of 4")
	items.append_array(_load_items().slice(0, 3))
	strip.set_items(items)
	_check(is_equal_approx(strip.custom_minimum_size.y, ItemStrip.SLOT * 2.0), "6 items wrap to a second row")
	await _frames(2)
	strip.free()
