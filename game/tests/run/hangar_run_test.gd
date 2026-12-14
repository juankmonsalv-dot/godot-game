extends SceneTree
## Plays a real run up to the first boss: the hangar must open (paused) after
## the item pick of the floor before the boss, take 1 card and 1 item, and
## then start the boss floor. Uses floors 6 and 7 as the run's floors 1 and 2.
## Run: godot --headless --path game -s res://tests/run/hangar_run_test.gd

const RUN_SCENE_PATH: String = "res://levels/run/run.tscn"
const MAX_FRAMES: int = 12000
const TIME_SCALE: float = 10.0

var _frames: int = 0
var _hangar_seen: bool = false
var _deck_before: int = 0
var _items_before: int = 0


func _initialize() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.max_physics_steps_per_frame = 16
	var run: Node = (load(RUN_SCENE_PATH) as PackedScene).instantiate()
	var floors: Array[WaveData] = [
		load("res://data/waves/floor_06.tres") as WaveData,
		load("res://data/waves/floor_07.tres") as WaveData,
	]
	run.set(&"floors", floors)
	root.add_child(run)
	current_scene = run


func _process(_delta: float) -> bool:
	_frames += 1
	var run: Node = current_scene
	if run == null:
		return false
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var hand: CardHand = run.get_node("CardHand")
	var reward: RewardScreen = run.get_node("RewardScreen")
	var player: Player = run.get_node("Player")
	var item_offer: ItemOffer = run.get_node("ItemOffer")
	var inventory: ItemInventory = run.get_node("ItemInventory")
	var hangar: HangarScreen = run.get_node("HangarScreen")
	(run.get_node("EventDirector") as EventDirector).event_chance = 0.0
	player.invulnerability_time = 9.0
	if _frames % 4 == 0 and spawner.is_running and not _hangar_seen:
		for enemy: Enemy in spawner.get_active_enemies():
			enemy.take_damage(999)
	if reward.visible and _frames % 10 == 0:
		reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
	if item_offer.is_open and _frames % 30 == 0:
		player.global_position = item_offer.get_pickups()[0].global_position
	if hangar.visible and not _hangar_seen and _frames % 10 == 0:
		_hangar_seen = true
		if not paused:
			return _fail("the game should be paused in the hangar")
		if spawner.is_running:
			return _fail("the boss floor started before the hangar closed")
		if int(root.get_node("GameState").get(&"floor_number")) != 2:
			return _fail("the hangar should open before floor 2 (the boss)")
		_deck_before = hand.collection.size()
		_items_before = inventory.items.size()
		hangar.select(0, 0)
		hangar.confirm()
	if _hangar_seen and spawner.is_running and is_instance_valid(spawner.current_boss):
		if paused:
			return _fail("the boss floor runs paused")
		if hand.collection.size() != _deck_before + 1:
			return _fail("the hangar card was not added to the deck")
		if inventory.items.size() != _items_before + 1:
			return _fail("the hangar item was not added")
		if hangar.visible:
			return _fail("the hangar is still open")
		print("OK: hangar before the boss, deck %d cards, %d items" % [hand.collection.size(), inventory.items.size()])
		return true
	if _frames > MAX_FRAMES:
		return _fail("timed out (hangar seen: %s)" % _hangar_seen)
	return false


func _fail(reason: String) -> bool:
	push_error("Hangar run test failed: " + reason)
	quit(1)
	return true
