extends SceneTree
## Loading screens: tips never repeat back to back; Jugar opens the run behind the
## LoadingScreen (ship, tip, bar) that leaves on its own once the run is in; the portal
## trip screen shows the floor and destination and is gone when its time is up.
## Run: godot --headless --path game -s res://tests/loading/loading_test.gd
## Exits with code 1 if any check fails.

const MAX_FRAMES: int = 1200

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_tips()
	await _test_travel_overlay()
	await _test_run_loading()
	print("loading_test: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _test_tips() -> void:
	var tips_class: GDScript = load("res://ui/loading/loading_tips.gd")
	var previous: String = ""
	var repeated: bool = false
	for i: int in 50:
		var tip: String = tips_class.call(&"pick")
		repeated = repeated or tip == previous or tip.is_empty()
		previous = tip
	_check(not repeated, "tips: never empty, never the same twice in a row")


func _test_travel_overlay() -> void:
	var overlay: CanvasLayer = load("res://ui/loading/travel_overlay.gd").new()
	overlay.set(&"direction", Vector2.LEFT)
	overlay.set(&"floor_number", 4)
	overlay.set(&"destination", "Élite")
	root.add_child(overlay)
	overlay.call(&"play", 0.2)
	_check(not String(overlay.call(&"get_tip")).is_empty(), "trip screen: shows a tip")
	var title: Label = overlay.find_children("*", "Label", true, false)[0] as Label
	_check(title.text == "PISO 4", "trip screen: shows the floor ahead (%s)" % title.text)
	await create_timer(0.5).timeout
	_check(not is_instance_valid(overlay), "trip screen: gone when the tunnel time is up")


func _test_run_loading() -> void:
	# The route map waits for a pick: this test is about the loading screen.
	RunMap.auto_pick = true
	var game: Node = root.get_node("Game")
	var catalog: Resource = load(game.get(&"SHIP_CATALOG_PATH"))
	var ships: Array = catalog.get(&"ships") if catalog != null else []
	if not ships.is_empty():
		game.set(&"selected_ship", ships[ships.size() - 1])
	game.call(&"change_screen", "run")
	_check(bool(game.call(&"is_loading")), "Jugar: the loading screen is up at once")
	var screen: Node = null
	for child: Node in game.get_children():
		if child.get_script() == load("res://ui/loading/loading_screen.gd"):
			screen = child
	_check(screen != null and not String(screen.call(&"get_tip")).is_empty(), "Jugar: the loading screen shows a tip")
	game.call(&"change_screen", "run")  # a second press while loading is ignored
	var frames: int = 0
	while bool(game.call(&"is_loading")) and frames < MAX_FRAMES:
		await process_frame
		frames += 1
	await process_frame  # its queue_free lands at the end of the frame
	_check(current_scene != null and current_scene.name == "Run", "Jugar: the run opened (%d frames)" % frames)
	_check(String(game.get(&"current_screen")) == "run", "Jugar: current_screen is run")
	_check(not is_instance_valid(screen), "Jugar: the loading screen left on its own")
