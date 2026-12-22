extends SceneTree
## Leaving a run: Esc pauses (Continue unpauses, Esc over the reward keeps
## the pause), Main menu goes back, and after the ship dies Enter goes back.
## Exits with code 1 if something breaks.
## Run: godot --headless --path game -s res://tests/main_menu/run_exit_test.gd

const MAX_FRAMES: int = 3000

var _frames: int = 0
var _step: int = 0
var _wait: int = 0
var _report_since: int = -1


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	change_scene_to_file("res://levels/run/run.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > MAX_FRAMES:
		return _fail("timed out at step %d" % _step)
	if _wait > 0:
		_wait -= 1
		return false
	var scene: Node = current_scene
	if scene == null:
		return false
	match _step:
		0:
			if scene.name != "Run":
				return false
			_press_action(&"ui_cancel")
			_wait = 2
		1:
			var pause: PauseMenu = scene.get_node("PauseMenu")
			if not pause.is_open or not paused:
				return _fail("Esc did not pause")
			_press(pause, "OptionsButton")
			_press_action(&"ui_cancel")
			_wait = 2
		2:
			var pause: PauseMenu = scene.get_node("PauseMenu")
			if not pause.is_open or (pause.find_child("OptionsMenu", true, false) as Control).visible:
				return _fail("Esc in options should close only the options")
			_press(pause, "ContinueButton")
			if pause.is_open or paused:
				return _fail("Continue did not unpause")
			# Over a paused screen (the reward) the pause is kept on close.
			paused = true
			pause.open()
			pause.close()
			if not paused:
				return _fail("closing the pause menu unpaused the reward")
			paused = false
			pause.open()
			_press(pause, "MenuButton")
			_wait = 3
		3:
			if scene.name != "MainMenu" or paused:
				return _fail("Main menu button did not go back (%s)" % scene.name)
			root.get_node("Game").call("change_screen", "run")
			_wait = 3
		4:
			if scene.name != "Run":
				return false
			(scene.get_node("Player") as Player).take_damage(9999)
			_wait = 2
		5:
			var pause: PauseMenu = scene.get_node("PauseMenu")
			if pause.enabled:
				return _fail("pause still enabled after death")
			if (scene.get_node("TouchControls") as TouchControls).enabled:
				return _fail("touch controls still take the taps after death")
			# The report ignores the keys for a moment, so it is not skipped by accident.
			if _report_since < 0:
				_report_since = Time.get_ticks_msec()
			if Time.get_ticks_msec() - _report_since <= RunSummaryScreen.KEY_GUARD_MS:
				return false
			_press_action(&"ui_accept")
			_wait = 3
		6:
			if scene.name != "MainMenu":
				return _fail("Enter after death did not go to the menu")
			print("run_exit_test: OK")
			quit(0)
			return true
	_step += 1
	return false


func _press(node: Node, button_name: String) -> void:
	(node.find_child(button_name, true, false) as Button).pressed.emit()


func _press_action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)


func _fail(message: String) -> bool:
	push_error("run_exit_test: " + message)
	quit(1)
	return true
