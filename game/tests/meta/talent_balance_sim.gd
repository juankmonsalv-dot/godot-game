extends SceneTree
## Balance check of the talent trees: a simple bot (kites the closest enemy,
## aims at it, holds fire, plays cards and the ability) plays RUNS runs per
## ship without talents and with a tree build up to ShipTalents.CAP. Prints the average floor
## reached; fails if the tree build adds more than MAX_FLOOR_GAIN on average.
## Only combat floors and bosses (RunMap.auto_pick), no random events.
## Slow (minutes): not part of the quick tests.
## Run: godot --headless --path game -s res://tests/meta/talent_balance_sim.gd [-- runs=6 ship=tank nodes=hull_1,arsenal_3]

const SHIPS_PATH: String = "res://data/ships/ship_catalog.tres"
const MAX_FLOOR_GAIN: float = 1.0
const TIME_SCALE: float = 8.0
## Game seconds before a run is cut (counts as the floor it is on).
const MAX_RUN_SECONDS: float = 1200.0
const KITE_DISTANCE: float = 330.0

var runs: int = 6
var _ships: Array = []
var _queue: Array = []  # [ship, full_tree]
var _results: Dictionary = {}  # "id:base"/"id:tree" -> Array[int]
var _current: Array = []
var _run_time: float = 0.0
var _frames: int = 0
var _home: Vector2 = Vector2.ZERO
var _strafe: float = 1.0
var _profile: Node
var _only: StringName = &""
## Debug: the "tree" runs own only these node ids.
var _nodes: PackedStringArray = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("runs="):
			runs = maxi(1, int(arg.substr(5)))
		elif arg.begins_with("nodes="):
			_nodes = arg.substr(6).split(",")
		elif arg.begins_with("ship="):
			_only = StringName(arg.substr(5))
	RunMap.auto_pick = true
	Engine.time_scale = TIME_SCALE
	Engine.max_physics_steps_per_frame = 16
	_profile = root.get_node("Profile")
	_profile.set(&"file_path", "user://talent_balance_sim_%d.json" % OS.get_process_id())
	_profile.set(&"show_notices", false)
	for ship: Variant in (load(SHIPS_PATH) as Resource).get(&"ships"):
		if _only == &"" or ship.id == _only:
			_ships.append(ship)
	for ship: Variant in _ships:
		for full: bool in [false, true]:
			for i: int in runs:
				_queue.append([ship, full])
	physics_frame.connect(_on_physics_frame)
	_next_run.call_deferred()


func _next_run() -> void:
	if _queue.is_empty():
		_report()
		return
	_current = _queue.pop_front()
	var ship: Variant = _current[0]
	ShipTalents.reset(_profile, ship)
	if _current[1]:
		# A build up to ShipTalents.CAP: branches in order (deep in the first),
		# or only the `nodes=` ids.
		_profile.add_cores(1000)
		var bought: bool = true
		while bought:
			bought = false
			for node: Variant in ship.talents:
				if ShipTalents.get_owned_rival(_profile, ship, node) == null \
						and (_nodes.is_empty() or _nodes.has(String(node.id))) and ShipTalents.buy(_profile, ship, node):
					bought = true
					break
	root.get_node("Game").set(&"selected_ship", ship)
	_run_time = 0.0
	_frames = 0
	change_scene_to_file("res://levels/run/run.tscn")


## Game time from physics steps: a slow machine plays the same run, slower.
func _on_physics_frame() -> void:
	if not _current.is_empty() and not paused:
		_run_time += Engine.time_scale / Engine.physics_ticks_per_second


func _process(_delta: float) -> bool:
	var run: Node = current_scene
	if run == null or _current.is_empty() or run.name != "Run":
		return false
	_frames += 1
	var player: Player = run.get_node("Player")
	var floor_number: int = root.get_node("GameState").get(&"floor_number")
	if _frames == 2:
		_home = player.global_position
		run.get_node("DecisionDirector").set(&"chance", 0.0)
		(run.get_node("EventDirector") as EventDirector).event_chance = 0.0
	if player.is_dead or _run_time > MAX_RUN_SECONDS:
		_finish(floor_number)
		return false
	_pilot(run, player)
	if OS.has_environment("SIM_DEBUG") and _frames % 1500 == 0:
		var alive: int = 0
		for child: Node in run.get_node("WaveSpawner").get_children():
			if child is Enemy and (child as Enemy).is_active:
				alive += 1
		print("dbg t=%.0f floor=%d paused=%s hp=%d pos=%s enemies=%d running=%s offer=%s" % [_run_time, floor_number,
				paused, player.hp, player.global_position, alive, run.get_node("WaveSpawner").is_running,
				run.get_node("ItemOffer").is_open])
	return false


func _pilot(run: Node, player: Player) -> void:
	var reward: Node = run.get_node("RewardScreen")
	if reward.visible and _frames % 10 == 0:
		reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
	var offer: ItemOffer = run.get_node("ItemOffer")
	if offer.is_open and _frames % 20 == 0:
		var cards: Array = offer.get_screen().get_cards()
		if not cards.is_empty() and not cards[0].disabled:
			cards[0].emit_signal(&"pressed")
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	var target: Node2D = null
	var best: float = INF
	for child: Node in spawner.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.is_active:
			var d: float = player.global_position.distance_squared_to(enemy.global_position)
			if d < best:
				best = d
				target = enemy
	var move := Vector2.ZERO
	if target != null:
		var to_target: Vector2 = target.global_position - player.global_position
		player.aim_direction = to_target.normalized()
		# Short range ships (Taladro) have to come close.
		var reach: float = player.projectile_speed * player.projectile_lifetime * 0.75
		var away: Vector2 = Vector2.ZERO
		if to_target.length() < minf(KITE_DISTANCE, reach * 0.8):
			away = -to_target.normalized()
		elif to_target.length() > reach:
			away = to_target.normalized()
		if _frames % 240 == 0:
			_strafe = -_strafe
		move = away + to_target.normalized().orthogonal() * _strafe * 0.8
		Input.action_press(Player.ACTION_SHOOT)
	else:
		Input.action_release(Player.ACTION_SHOOT)
	var home: Vector2 = _home - player.global_position
	if home.length() > 380.0:
		move += home.normalized() * 1.5
	_set_move(move)
	# Ability when an enemy is close, cards whenever possible.
	if target != null and sqrt(best) < 200.0 and _frames % 6 == 0:
		Input.action_press(ShipAbilityController.ACTION)
	else:
		Input.action_release(ShipAbilityController.ACTION)
	if target != null and _frames % 30 == 0:
		var hand: CardHand = run.get_node("CardHand")
		for slot: int in hand.hand_size:
			if hand.play_slot(slot):
				break


func _set_move(move: Vector2) -> void:
	var pairs: Array = [[Player.ACTION_RIGHT, move.x > 0.3], [Player.ACTION_LEFT, move.x < -0.3],
			[Player.ACTION_DOWN, move.y > 0.3], [Player.ACTION_UP, move.y < -0.3]]
	for pair: Array in pairs:
		if pair[1]:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


func _finish(floor_number: int) -> void:
	var key: String = "%s:%s" % [_current[0].id, "tree" if _current[1] else "base"]
	if not _results.has(key):
		_results[key] = []
	_results[key].append(floor_number)
	print("%s -> floor %d (%.0f s)" % [key, floor_number, _run_time])
	_current = []
	for action: StringName in [Player.ACTION_SHOOT, ShipAbilityController.ACTION]:
		Input.action_release(action)
	_set_move(Vector2.ZERO)
	_next_run.call_deferred()


func _report() -> void:
	var failed: bool = false
	print("\nship      base   tree   gain")
	for ship: Variant in _ships:
		var base: float = _average(_results.get("%s:base" % ship.id, []))
		var tree: float = _average(_results.get("%s:tree" % ship.id, []))
		var gain: float = tree - base
		failed = failed or gain > MAX_FLOOR_GAIN
		print("%-8s %5.2f  %5.2f  %+5.2f%s" % [ship.id, base, tree, gain, "  TOO STRONG" if gain > MAX_FLOOR_GAIN else ""])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_profile.get(&"file_path")))
	print("talent_balance_sim: %s" % ("FAILED" if failed else "OK"))
	quit(1 if failed else 0)


func _average(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var total: float = 0.0
	for value: Variant in values:
		total += value
	return total / values.size()
