extends SceneTree
## Screenshots of the secret stage in the real run: the fragment among the
## boss's items, the counter, the rift, stage 4, its boss, the ending.
## Run: godot --path game --resolution 1920x1080 --fixed-fps 60 -s res://tests/secret_stage/secret_stage_capture.gd -- /abs/dir

var _out: String = "user://"
var _run_scene: Node
var _tools: DebugRunTools


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var profile: Node = root.get_node(^"Profile")
	profile.set(&"file_path", "user://secret_stage_capture.json")
	profile.set(&"show_notices", false)
	profile.call(&"load_profile")
	profile.call(&"reset")
	RenderingServer.render_loop_enabled = false
	root.get_node(^"Game").set(&"selected_ship", load("res://data/ships/fighter.tres"))
	change_scene_to_file("res://levels/run/run.tscn")
	await _frames(10)
	_run_scene = current_scene
	_tools = DebugRunTools.new(self)
	(_run_scene.get_node("EventDirector") as EventDirector).event_chance = 0.0
	_run_scene.get_node("DecisionDirector").set(&"chance", 0.0)
	var secret: SecretSignal = _run_scene.get_node("SecretSignal")
	var player: Player = _run_scene.get_node("Player")
	var spawner: WaveSpawner = _run_scene.get_node("WaveSpawner")
	player.damage_filters.append(func(_amount: int) -> int: return 0)

	_tools.go_to_floor(7)
	await _beat_boss(spawner)
	var offer: ItemOffer = _run_scene.get_node("ItemOffer")
	await _wait_for(func() -> bool: return offer.is_open and offer.get_screen().visible)
	await _frames(50)
	await _save("1-offer")
	var cards: Array = offer.get_screen().get_cards()
	(cards.back() as ItemChoiceCard).pressed.emit()
	await _frames(50)
	await _save("2-counter")

	_tools.open_rift()
	await _beat_boss(spawner)
	var route: RouteDirector = _run_scene.get_node("RouteDirector")
	await _wait_for(func() -> bool: return secret.is_rift_open and route.is_choosing and not route.portals.is_empty())
	var portal: Node2D = route.portals[0]
	player.global_position = portal.global_position + (route.player.global_position - portal.global_position).normalized() * 260.0
	await _frames(60)
	await _save("3-rift")
	player.global_position = portal.global_position
	await _wait_for(func() -> bool: return spawner.is_running)
	await _frames(300)
	await _save("4-stage")
	_tools.go_to_floor(24)
	await _wait_for(func() -> bool: return is_instance_valid(spawner.current_boss) and spawner.current_boss.is_fighting)
	var boss: Singular = spawner.current_boss as Singular
	boss.apply_damage(ceili(boss.max_health * 0.4))
	player.global_position = boss.global_position + Vector2(-60.0, 330.0)
	await _wait_for(func() -> bool: return boss.attack == Singular.Attack.SPIRAL)
	player.global_position = boss.global_position + Vector2(-60.0, 330.0)
	await _frames(150)
	await _save("5-boss")
	await _beat_boss(spawner)
	await _wait_for(func() -> bool: return _run_scene.get(&"_origin_ending") != null)
	await _frames(480)
	await _save("6-ending")
	quit()


## Kills the boss and takes the first choice of whatever opens next, except the items.
func _beat_boss(spawner: WaveSpawner) -> void:
	await _wait_for(func() -> bool: return is_instance_valid(spawner.current_boss) and spawner.current_boss.is_fighting)
	while is_instance_valid(spawner.current_boss) and spawner.current_boss.is_fighting:
		spawner.current_boss.apply_damage(ceili(spawner.current_boss.max_health * 0.1))
		await _frames(4)


func _wait_for(condition: Callable) -> void:
	var offer: ItemOffer = _run_scene.get_node("ItemOffer")
	var reward: RewardScreen = _run_scene.get_node("RewardScreen")
	for i: int in 3000:
		if condition.call():
			return
		if i % 15 == 0:
			if reward.visible:
				reward.get_node("%Choices").get_child(0).emit_signal(&"pressed")
			var key_screen: KeyFoundScreen = _run_scene.get(&"_key_screen") as KeyFoundScreen
			if key_screen != null and key_screen.is_open():
				key_screen.call(&"_close")
			if offer.is_open and offer.get_screen().visible:
				(offer.get_screen().get_cards()[0] as ItemChoiceCard).pressed.emit()
		await process_frame
	push_error("capture: gave up waiting")


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _save(shot: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(3)
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot])
	RenderingServer.render_loop_enabled = false  # Much faster between shots.
	print("saved %s (frame %d)" % [shot, Engine.get_process_frames()])
