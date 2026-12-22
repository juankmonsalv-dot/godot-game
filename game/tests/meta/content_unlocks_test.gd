extends SceneTree
## Unlockable ships, cards and decision events: the real catalog locks the
## right ids, ships open in a chain (boss with Caza → Tanque, boss with Tanque
## → Láser, stage 2 boss → Cristal), test mode opens every ship, locked events
## never show up and every unlock id names real content.
## Run: godot --headless --path game -s res://tests/meta/content_unlocks_test.gd

const PROFILE_SCRIPT: String = "res://autoload/profile.gd"
const CATALOG_PATH: String = "res://data/meta/milestone_catalog.tres"
const SHIPS_PATH: String = "res://data/ships/ship_catalog.tres"
const DECISIONS_PATH: String = "res://data/decisions/decision_pool.tres"
const TEST_PATH: String = "user://content_unlocks_test.json"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_clean()
	_test_ship_chain()
	_test_real_ids()
	_test_decision_locks()
	_clean()
	if _failures == 0:
		print("content_unlocks_test: OK")
	quit(1 if _failures > 0 else 0)


## Removes the test save and its backup: Profile falls back to the .bak, so a
## leftover one would make the next run start with old unlocks.
func _clean() -> void:
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_ship_chain() -> void:
	var ships: ShipCatalog = load(SHIPS_PATH) as ShipCatalog
	var profile: Node = (load(PROFILE_SCRIPT) as GDScript).new()
	profile.file_path = TEST_PATH
	profile.catalog = load(CATALOG_PATH)
	profile.show_notices = false
	root.add_child(profile)
	_check(_open_ids(ships, profile) == ["fighter"], "new profile: only the Caza (got %s)" % [_open_ids(ships, profile)])
	_check(ships.get_unlocked(profile, true).size() == 9, "test mode opens every ship")
	_check(profile.get_locked_ids("card:").size() == 9, "the 9 signature cards start locked")
	profile.add_stat(ProfileStats.ship_bosses(&"fighter"))
	_check(_open_ids(ships, profile) == ["fighter", "tank"], "boss with the Caza opens the Tanque")
	_check(not profile.get_locked_ids("card:").has(&"ace_rush"), "and the Caza card")
	profile.add_stat(ProfileStats.ship_bosses(&"tank"))
	_check(_open_ids(ships, profile).has("laser"), "boss with the Tanque opens the Láser")
	profile.add_stat(ProfileStats.stage_boss(2))
	_check(_open_ids(ships, profile).size() == 4, "stage 2 boss opens the Cristal")
	for step: Array in [[&"laser", "swarm"], [&"swarm", "drill"], [&"drill", "ghost"],
			[&"ghost", "reactor"], [&"reactor", "cultist"]]:
		_check(not _open_ids(ships, profile).has(step[1]), "%s starts locked" % step[1])
		profile.add_stat(ProfileStats.ship_bosses(step[0]))
		_check(_open_ids(ships, profile).has(step[1]), "boss with %s opens %s" % [step[0], step[1]])
	profile.queue_free()


func _test_real_ids() -> void:
	var catalog: MilestoneCatalog = load(CATALOG_PATH) as MilestoneCatalog
	var ships: ShipCatalog = load(SHIPS_PATH) as ShipCatalog
	var decisions: DecisionPool = load(DECISIONS_PATH) as DecisionPool
	var cards: Dictionary = {}
	for ship: ShipData in ships.ships:
		_check(ship.signature_cards.size() == 1, "%s has one signature card" % ship.id)
		for card: CardData in ship.signature_cards:
			_check(card.rarity == CardData.Rarity.RARE, "%s is rare" % card.id)
			cards[String(card.id)] = true
	var bad: Array[String] = []
	for unlock_id: String in catalog.get_locked("ship:", {}, {}):
		if ships.get_ship(StringName(unlock_id.substr(5))) == null:
			bad.append(unlock_id)
	for unlock_id: String in catalog.get_locked("card:", {}, {}):
		if not cards.has(unlock_id.substr(5)):
			bad.append(unlock_id)
	var events: Array[String] = catalog.get_locked("event:", {}, {})
	for unlock_id: String in events:
		if decisions.find(StringName(unlock_id.substr(6))) == null:
			bad.append(unlock_id)
	_check(bad.is_empty(), "every ship:/card:/event: unlock names real content %s" % [bad])
	_check(events.size() == 3, "3 decision events start locked (got %d)" % events.size())


func _test_decision_locks() -> void:
	var pool: DecisionPool = load(DECISIONS_PATH) as DecisionPool
	pool.locked_ids = {&"card_smuggler": true, &"cloning_bay": true}
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen: Array[StringName] = []
	for i: int in 30:
		var picked: DecisionEventData = pool.pick(5, rng, seen)
		if picked != null:
			seen.append(picked.id)
	_check(not seen.has(&"card_smuggler") and not seen.has(&"cloning_bay"), "locked events never show up")
	pool.locked_ids = {}


func _open_ids(ships: ShipCatalog, profile: Node) -> Array[String]:
	var ids: Array[String] = []
	for ship: ShipData in ships.get_unlocked(profile):
		ids.append(String(ship.id))
	return ids


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		push_error("FAIL " + label)
