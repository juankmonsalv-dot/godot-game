extends SceneTree
## Saves pictures of the endless floors: the two portals, the curse choice, a
## pair of bosses and the report of a ship lost past its win.
## Run (needs a screen): godot --path game -s res://tests/endless/endless_capture.gd -- --out=/tmp/cap

var _out: String = "/tmp"


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	var profile: Node = root.get_node(^"Profile")
	profile.file_path = "user://endless_capture.json"
	profile.show_notices = false
	profile.load_profile()
	root.get_node(^"Game").set(&"selected_ship", load("res://data/ships/fighter.tres"))
	var run: Node = (load("res://levels/run/run.tscn") as PackedScene).instantiate()
	var state: Node = root.get_node(^"GameState")
	root.add_child(run)
	current_scene = run
	state.set(&"floor_number", 20)
	var route: Node = run.get_node("RouteDirector")
	var player: Node2D = run.get_node("Player")
	route.travel_enabled = false
	run.get_node("PauseMenu").set(&"enabled", false)
	await create_timer(4.5).timeout
	run.get_node("WaveSpawner").call(&"stop_wave")
	run._offer_way_home()
	await create_timer(1.0).timeout
	player.global_position = route.portals[1].global_position + Vector2(-330.0, 20.0)
	await create_timer(1.6).timeout
	await _shoot("portals")
	run.get_node("RunTracker").record_win()
	var endless := EndlessRun.new(20, run._rng)
	run._endless = endless
	route.clear()
	run.get_node("RunHud").hide_banner()
	var decisions: Node = run.get_node("DecisionDirector")
	decisions.run_event(endless.make_curse_event(21, 6))
	await create_timer(1.0).timeout
	await _shoot("curses")
	decisions.screen.choose(0)
	decisions.screen.close()
	run.get_node("RunTracker").start_endless(20)
	player.set(&"max_hp", 500)
	player.set(&"hp", 500)
	state.set(&"floor_number", 30)
	run.floors = run.floors.duplicate()
	endless.extend(run.floors, 30)
	var spawner: WaveSpawner = run.get_node("WaveSpawner")
	spawner.start_wave(run.floors[29], player)
	run.get_node("RunHud").show_banner("Sin fin · Piso 30 · Profundidad 10 · Jefe: %s + %s" % [
			run.floors[29].boss.display_name, run.floors[29].partner_boss.display_name])
	await create_timer(5.0).timeout
	await _shoot("pair")
	var tracker: RunTracker = run.get_node("RunTracker")
	for number: int in range(21, 31):
		state.call(&"advance_floor") if number > 21 else state.set(&"floor_number", 21)
		tracker._on_floor_changed(number)
		tracker.summary.begin_floor(number)
		tracker.summary.log_floor(&"floor_kills", 40 + number)
	HitSource.mark(&"corsair")
	player.call(&"take_damage", 99999)
	await create_timer(4.0).timeout
	await _shoot("report")
	quit()


func _shoot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot])
