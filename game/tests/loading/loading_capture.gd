extends SceneTree
## Saves one picture of each loading screen (manual check).
## Run: xvfb-run -a godot --rendering-driver opengl3 --path game -s res://tests/loading/loading_capture.gd -- <out_dir>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	root.size = Vector2i(1600, 900)
	var catalog: Resource = load("res://data/ships/ship_catalog.tres")
	var screen: LoadingScreen = LoadingScreen.new()
	root.add_child(screen)
	screen.call(&"_show_ship", catalog.get(&"ships")[1])
	screen.progress = 0.62
	for i: int in 20:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("run-loading.png"))
	screen.free()
	var trip := TravelOverlay.new()
	trip.direction = Vector2.UP
	trip.floor_number = 5
	trip.destination = "Élite"
	root.add_child(trip)
	trip.get_node("Fill").modulate.a = 1.0
	for i: int in 20:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join("portal-trip.png"))
	quit()
