extends SceneTree
## Item pool that grows with milestones: locked items never show up in offers,
## milestones unlock them, old saves with reached milestones count as unlocked,
## test mode plays with every item and the real catalog only names real items.
## Run: godot --headless --path game -s res://tests/meta/item_unlocks_test.gd

const PROFILE_SCRIPT: String = "res://autoload/profile.gd"
const CATALOG_PATH: String = "res://data/meta/milestone_catalog.tres"
const POOL_PATH: String = "res://data/items/item_pool.tres"
const TEST_PATH: String = "user://item_unlocks_test.json"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean()
	_test_pool_filter()
	_test_profile_locks()
	_test_real_catalog()
	_clean()
	if _failures == 0:
		print("item_unlocks_test: OK")
	quit(1 if _failures > 0 else 0)


func _test_pool_filter() -> void:
	var pool: ItemPool = ItemPool.new()
	for i: int in 6:
		var item: ItemData = ItemData.new()
		item.id = StringName("it_%d" % i)
		item.rarity = ItemData.Rarity.KEY if i >= 4 else ItemData.Rarity.FILLER
		pool.items.append(item)
	pool.locked_ids = {&"it_0": true, &"it_1": true, &"it_4": true}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var seen: Dictionary = {}
	for n: int in 200:
		for item: ItemData in pool.pick_random(3, rng):
			seen[item.id] = true
		for item: ItemData in pool.pick_boss(1, rng):
			seen[item.id] = true
	_check(not seen.has(&"it_0") and not seen.has(&"it_1") and not seen.has(&"it_4"),
			"locked items never show up")
	_check(seen.has(&"it_2") and seen.has(&"it_3") and seen.has(&"it_5"), "open items still show up")
	_check(pool.get_available_items().size() == 3, "available = catalog minus locked")
	pool.locked_ids = {}
	_check(pool.get_available_items().size() == 6, "no locks = every item")


func _test_profile_locks() -> void:
	var catalog: MilestoneCatalog = MilestoneCatalog.new()
	var condition: StatCondition = StatCondition.new()
	condition.stat = &"bosses_killed"
	condition.target = 1
	var milestone: MilestoneData = MilestoneData.new()
	milestone.id = &"boss_one"
	milestone.condition = condition
	milestone.unlocks = PackedStringArray(["item:laser", "item:drone", "key:stage_2"])
	catalog.milestones.append(milestone)
	var profile: Node = _new_profile(catalog)
	var locked: Dictionary = profile.get_locked_ids("item:")
	_check(locked.has(&"laser") and locked.has(&"drone") and locked.size() == 2,
			"items of unreached milestones are locked (only the item: prefix)")
	profile.add_stat(&"bosses_killed")
	_check(profile.get_locked_ids("item:").is_empty(), "reaching the milestone unlocks its items")
	# A save from before the milestone had unlocks: reached counts as unlocked.
	profile.reset()
	profile.grant_milestone(milestone)
	profile._unlocks.clear()
	_check(profile.get_locked("item:").is_empty(), "reached milestone opens its items even without saved unlocks")
	profile.queue_free()


func _test_real_catalog() -> void:
	var catalog: MilestoneCatalog = load(CATALOG_PATH) as MilestoneCatalog
	var pool: ItemPool = load(POOL_PATH) as ItemPool
	var ids: Dictionary = {}
	for item: ItemData in pool.items:
		ids[String(item.id)] = item
	var locked: Array[String] = catalog.get_locked("item:", {}, {})
	var missing: Array[String] = []
	for unlock_id: String in locked:
		if not ids.has(unlock_id.substr(5)):
			missing.append(unlock_id)
	_check(missing.is_empty(), "every item: unlock names a real item %s" % [missing])
	var open: int = ids.size() - locked.size()
	var share: float = float(open) / float(ids.size())
	_check(share >= 0.42 and share <= 0.54, "new profile starts with about half of the items (got %d of %d)" % [open, ids.size()])
	var boss_ready: int = 0
	for id: String in ids:
		var item: ItemData = ids[id]
		if not locked.has("item:" + id) and item.rarity >= ItemData.Rarity.KEY:
			boss_ready += 1
	_check(boss_ready >= 6, "enough key/legendary items open for boss rewards (got %d)" % boss_ready)
	var all_reached: Dictionary = {}
	for milestone: MilestoneData in catalog.milestones:
		all_reached[String(milestone.id)] = true
	_check(catalog.get_locked("item:", all_reached, {}).is_empty(), "every milestone reached = full pool")


func _new_profile(catalog: MilestoneCatalog) -> Node:
	var profile: Node = (load(PROFILE_SCRIPT) as GDScript).new()
	profile.file_path = TEST_PATH
	profile.catalog = catalog
	profile.show_notices = false
	root.add_child(profile)
	return profile


func _clean() -> void:
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
