extends SceneTree
## Touch controls: move stick, aim stick fires, card and pause buttons.
## Run: godot --headless --path game -s res://tests/touch_controls/touch_controls_test.gd

var _failures: int = 0
var _card_presses: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ship: Node = load("res://entities/player/player.tscn").instantiate()
	ship.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(ship)
	var controls: Node = load("res://ui/touch_controls/touch_controls.tscn").instantiate()
	controls.set(&"force_visible", true)
	root.add_child(controls)
	for i: int in 3:
		await process_frame
	var size: Vector2 = root.get_visible_rect().size

	# Move stick: left thumb dragged right and up.
	_touch(controls, 0, Vector2(300, 500), true)
	_drag(controls, 0, Vector2(400, 440))
	var move: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_check(move.x > 0.5 and move.y < -0.3, "move stick drives move actions (%s)" % move)
	_touch(controls, 0, Vector2(400, 440), false)
	move = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_check(move == Vector2.ZERO, "releasing the move stick stops the ship")

	# Aim stick: right thumb dragged down fires and turns the ship.
	_touch(controls, 1, Vector2(size.x * 0.6, 400), true)
	_drag(controls, 1, Vector2(size.x * 0.6, 520))
	_check(Input.is_action_pressed(&"shoot"), "aim stick fires")
	_check(ship.get(&"aim_direction").is_equal_approx(Vector2.DOWN), "aim stick sets aim (%s)" % ship.get(&"aim_direction"))
	_touch(controls, 1, Vector2(size.x * 0.6, 520), false)
	_check(not Input.is_action_pressed(&"shoot"), "releasing the aim stick stops firing")

	# Card button sends the card action.
	var center: Vector2 = controls.call(&"get_button_center", 2)
	var catcher := _ActionCatcher.new()
	root.add_child(catcher)
	_touch(controls, 2, center, true)
	_touch(controls, 2, center, false)
	await process_frame
	_check(catcher.seen.has(&"card_1"), "Q button sends card_1 (%s)" % [catcher.seen])

	# Ability button: absent without an ability, then fires it and shows the cooldown.
	var ability_center: Vector2 = controls.call(&"get_ability_center")
	_check(not controls.call(&"has_ability_button"), "no ability button without an ability")
	var ability_player: Node = load("res://entities/player/player.tscn").instantiate()
	ability_player.set(&"projectile_parent", root)
	root.add_child(ability_player)
	var controller: Node = load("res://systems/ships/ship_ability_controller.gd").new()
	controller.set(&"ability", load("res://data/ships/fighter.tres").get(&"ability"))
	ability_player.add_child(controller)
	await process_frame
	_check(controls.call(&"has_ability_button"), "ability button appears with the ability")
	_touch(controls, 1, Vector2(size.x * 0.6, 400), true)
	_drag(controls, 1, Vector2(size.x * 0.6, 520))
	_touch(controls, 0, Vector2(300, 500), true)
	_drag(controls, 0, Vector2(300, 400))
	_touch(controls, 3, ability_center, true)
	await process_frame
	await process_frame
	_check(ability_player.velocity.y < -400.0, "the dash follows the move stick (%s)" % ability_player.velocity)
	_check(not controller.call(&"is_ready"), "ability button uses the ability")
	_check(Input.is_action_pressed(&"shoot"), "the aim stick keeps firing meanwhile")
	_check(Input.is_action_pressed(&"move_up"), "the move stick keeps moving meanwhile")
	_touch(controls, 0, Vector2(300, 400), false)
	_touch(controls, 3, ability_center, false)
	_touch(controls, 1, Vector2(size.x * 0.6, 520), false)
	for i: int in 4:
		_check(ability_center.distance_to(controls.call(&"get_button_center", i)) > 116.0,
				"ability button clear of round button %d" % i)
	ability_player.queue_free()
	await process_frame
	await process_frame
	_check(not controls.call(&"has_ability_button"), "ability button leaves with the ship")

	# Paused tree: controls hide and give taps back to the menus.
	paused = true
	await process_frame
	_check(Input.emulate_mouse_from_touch, "menus get mouse-from-touch back while paused")
	paused = false
	await process_frame
	_check(not Input.emulate_mouse_from_touch, "live run turns mouse-from-touch off")

	# Run over with the tree still running (end-of-run report): same as paused.
	controls.set(&"enabled", false)
	await process_frame
	_check(Input.emulate_mouse_from_touch, "taps reach the report when the run turns the controls off")
	controls.set(&"enabled", true)
	await process_frame
	_check(not Input.emulate_mouse_from_touch, "turning the controls on takes the taps again")

	controls.queue_free()
	await process_frame
	_check(Input.emulate_mouse_from_touch, "leaving the run restores mouse-from-touch")
	print("touch_controls_test: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _touch(controls: Node, index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	controls.call(&"_input", event)


func _drag(controls: Node, index: int, position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	controls.call(&"_input", event)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)


class _ActionCatcher extends Node:
	var seen: Array[StringName] = []

	func _input(event: InputEvent) -> void:
		for action: StringName in [&"card_1", &"card_2", &"card_3"]:
			if event.is_action_pressed(action):
				seen.append(action)
