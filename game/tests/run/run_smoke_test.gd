extends SceneTree
## Plays the MVP run on its own: clears waves, plays cards, picks rewards,
## flies into an item after each floor and finally destroys the ship. Exits with code 1 if the flow breaks.
## Run: godot --headless --path game -s res://tests/run/run_smoke_test.gd

const TARGET_FLOOR: int = 5
const MAX_FRAMES: int = 12000
## Real floors send squads for about a minute: play them 10 times faster.
const TIME_SCALE: float = 10.0

var _frames: int = 0
var _rewards_seen: int = 0


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	Engine.time_scale = TIME_SCALE
	Engine.max_physics_steps_per_frame = 16
	change_scene_to_file("res://levels/run/run.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	var run: Node = current_scene
	if run == null:
		return false
	var game_state: Node = root.get_node("GameState")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var hand: CardHand = run.get_node("CardHand")
	var reward: RewardScreen = run.get_node("RewardScreen")
	var player: Player = run.get_node("Player")
	var item_offer: ItemOffer = run.get_node("ItemOffer")
	var inventory: ItemInventory = run.get_node("ItemInventory")
	# Plain floors only: random events (a storm jamming slot 0, a black hole)
	# would make this flow flaky. tests/events/ covers them.
	(run.get_node("EventDirector") as EventDirector).event_chance = 0.0
	# Decision events wait for a choice: tests/decisions/ covers them.
	run.get_node("DecisionDirector").set(&"chance", 0.0)
	if _frames % 4 == 0 and spawner.is_running:
		for child: Node in spawner.get_children():
			var enemy: Enemy = child as Enemy
			if enemy != null and enemy.is_active:
				enemy.take_damage(999)
		hand.energy = hand.max_energy
		hand.draw_delay = 0.0
		# Multi-use cards can be cooling down: any slot will do, unless all wait.
		var played: bool = false
		var waiting: bool = false
		for slot: int in hand.hand_size:
			if hand.play_slot(slot):
				played = true
				break
			waiting = waiting or hand.get_slot_state(slot) == CardHand.SlotState.COOLDOWN
		if not played and not waiting:
			return _fail("could not play a card")
	if reward.visible and _frames % 10 == 0:
		if not paused:
			return _fail("game should be paused on the reward screen")
		_rewards_seen += 1
		reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
	if item_offer.is_open and _frames % 30 == 0:
		if not paused:
			return _fail("game should wait paused while the item cards are up")
		if spawner.is_running:
			return _fail("next wave started before an item was taken")
		if not item_offer.get_screen().visible:
			return _fail("item cards not shown")
		# Click the first card: the real button press picks it.
		var card: ItemChoiceCard = item_offer.get_screen().get_cards()[0]
		if not card.disabled:
			card.emit_signal(&"pressed")
	if game_state.get(&"floor_number") == TARGET_FLOOR and not player.is_dead:
		player.invulnerability_time = 0.0
		player.take_damage(player.hp)
	if player.is_dead and _frames % 30 == 0:
		var summary: Node = run.get(&"_summary_screen")
		if summary == null or not summary.call(&"is_open"):
			return _fail("run summary screen not shown")
		# Items are taken after floors 1..3; the ship dies while floor 4's are on offer.
		var expected_items: int = TARGET_FLOOR - 2
		if inventory.items.size() != expected_items:
			return _fail("expected %d items, got %d" % [expected_items, inventory.items.size()])
		if not item_offer.get_choices().is_empty():
			return _fail("item choice left open after game over")
		print("OK: %d rewards, %d items, deck %d cards, money %d" % [_rewards_seen, inventory.items.size(), hand.collection.size(), game_state.get(&"money")])
		return true
	if _frames > MAX_FRAMES:
		return _fail("timed out on floor %d" % game_state.get(&"floor_number"))
	return false


func _fail(reason: String) -> bool:
	push_error("Run smoke test failed: " + reason)
	quit(1)
	return true
