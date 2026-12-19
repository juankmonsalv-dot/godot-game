extends SceneTree
## Main menu flow: Test with no scene warns, Options changes volume, Test
## opens a scene with the debug panel (gold and skip wave), Play opens the run.
## Exits with code 1 if something breaks.
## Run: godot --headless --path game -s res://tests/main_menu/main_menu_test.gd

const MAX_FRAMES: int = 3000

var _frames: int = 0
var _step: int = 0
var _wait: int = 0


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	Engine.time_scale = 10.0
	change_scene_to_file("res://ui/menus/main_menu/main_menu.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > MAX_FRAMES:
		return _fail("timed out at step %d" % _step)
	if _wait > 0:
		_wait -= 1
		return false
	var game: Node = root.get_node("Game")
	var scene: Node = current_scene
	if scene == null:
		return false
	match _step:
		0:
			if scene.name != "MainMenu":
				return _fail("main scene is not the menu")
			var config: TestLaunchConfig = TestLaunchConfig.new()
			game.set("test_config", config)
			_press(scene, "TestButton")
			if not scene.call("is_toast_visible"):
				return _fail("empty Test did not warn")
			if current_scene != scene or game.get("is_test_mode"):
				return _fail("empty Test left the menu")
		1:
			_press(scene, "OptionsButton")
			var options: OptionsMenu = scene.get_node("OptionsMenu")
			if not options.visible:
				return _fail("options did not open")
			(scene.find_child("VolumeSlider", true, false) as HSlider).value = 50.0
			var settings: Node = root.get_node("Settings")
			if not is_equal_approx(float(settings.get("master_volume")), 0.5):
				return _fail("volume did not change")
			if absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) > 0.01:
				return _fail("bus volume not applied")
			options.close()
			if options.visible:
				return _fail("options did not close")
		2:
			var config: TestLaunchConfig = TestLaunchConfig.new()
			config.scene_path = "res://levels/run/run.tscn"
			game.set("test_config", config)
			_press(scene, "TestButton")
			# Short: at 10x time scale the floor's wave can hurt the default
			# ship fast, and step 3 is the one that makes it unkillable.
			_wait = 3
		3:
			if scene.name != "Run" or not game.get("is_test_mode"):
				return _fail("Test did not open the run in test mode (%s)" % scene.name)
			var spawner: WaveSpawner = scene.get_node("WaveSpawner")
			# This step only presses debug buttons: no fair fight, so a stray
			# hit at 10x time scale cannot kill the ship before "oleada" is hit.
			var player: Player = scene.get_node("Player")
			player.max_hp = 9999
			player.hp = 9999
			# The debug panel is optional (ui/debug/ can be deleted).
			var panel: Node = game.get_node_or_null("DebugPanel")
			if panel == null:
				if ResourceLoader.exists("res://ui/debug/debug_panel.tscn"):
					return _fail("no debug panel in test mode")
				_step = 4
				return false
			var money: int = root.get_node("GameState").get("money")
			_press_debug(panel, "+100 oro")
			if root.get_node("GameState").get("money") != money + 100:
				return _fail("add gold did not add money")
			if not spawner.is_running:
				_wait = 10
				return false
			var cleared: Array[bool] = [false]
			spawner.wave_cleared.connect(func(_w: WaveData) -> void: cleared[0] = true)
			_press_debug(panel, "oleada")
			if not cleared[0] or spawner.is_running:
				return _fail("skip wave did not clear the wave")
		4:
			game.call("change_screen", "main_menu")
			_wait = 5
		5:
			if scene.name != "MainMenu" or game.get_node_or_null("DebugPanel") != null:
				pass  # queue_free runs at frame end; check next step.
		6:
			if game.get("is_test_mode") or game.get_node_or_null("DebugPanel") != null:
				return _fail("debug panel stayed after leaving test mode")
			_press(scene, "PlayButton")
			_wait = 5
		7:
			# The ship dives into the portal, then the ship select screen (pick
			# any unlocked ship) opens the run behind the loading screen.
			if scene.name == "MainMenu":
				return false
			if scene.name == "ShipSelect":
				var buttons: Array[Button] = scene.call("get_ship_buttons")
				for button: Button in buttons:
					if not button.disabled:
						button.pressed.emit()
						break
				return false
			if scene.name != "Run" or game.get("current_screen") != "run":
				return _fail("Play did not open the run")
			print("main_menu_test: OK")
			quit(0)
			return true
	_step += 1
	return false


func _press(scene: Node, button_name: String) -> void:
	(scene.find_child(button_name, true, false) as Button).pressed.emit()


func _press_debug(panel: Node, text_part: String) -> void:
	for child: Node in panel.find_child("Actions", true, false).get_children():
		var button: Button = child as Button
		if button != null and button.text.contains(text_part):
			button.pressed.emit()
			return
	_fail("no debug button with '%s'" % text_part)


func _fail(message: String) -> bool:
	push_error("main_menu_test: " + message)
	quit(1)
	return true
