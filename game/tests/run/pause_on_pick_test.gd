extends SceneTree
## Esc right after picking an item (the chosen card still shows for a moment) must not leave the
## game paused for ever: the pause menu used to restore the pause of a screen already closed.
## Exits with code 1 if the tree stays paused.
## Run: godot --headless --path game -s res://tests/run/pause_on_pick_test.gd

const PAUSE_SCENE: String = "res://ui/menus/pause/pause_menu.tscn"
const POOL_PATH: String = "res://data/items/item_pool.tres"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var menu: Variant = (load(PAUSE_SCENE) as PackedScene).instantiate()
	root.add_child(menu)
	var offer := ItemOffer.new()
	root.add_child(offer)
	var pool: Variant = load(POOL_PATH)
	var choices: Array[ItemData] = [pool.items[0], pool.items[1]]
	offer.offer(choices, Vector2.ZERO, "Prueba")
	await process_frame
	_check(paused, "the choice pauses the game")
	await _press_cancel()
	_check(menu.is_open, "Esc opens the pause menu over the choice")
	await _press_cancel()
	_check(paused and not menu.is_open, "closing it goes back to the choice")
	offer.choose(0)
	await _press_cancel()
	await create_timer(0.6, true, false, true).timeout
	_check(not offer.is_open, "the item is taken")
	if menu.is_open:
		await _press_cancel()
	_check(not paused, "Esc right after the pick does not freeze the game")
	if _failures == 0:
		print("pause_on_pick_test: OK")
	quit(1 if _failures > 0 else 0)


func _press_cancel() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"ui_cancel"
		event.pressed = pressed
		Input.parse_input_event(event)
	await process_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		printerr("FAIL: ", message)
