class_name DebugPanel
extends CanvasLayer
## Debug panel shown over any scene opened with the main menu's Test button
## (Game adds it in test mode and removes it when you leave).
## Each action is a button plus a shortcut key. F1 hides or shows the panel.
##
## To add an action: one add_action() line in _register_actions() and a
## function that does the work and returns the text to show (or "" for none).
## Autoloads are reached by path (/root/...): class_name scripts compile
## before autoloads exist in -s tests.

const TOGGLE_KEY: Key = KEY_F1
const GOLD_AMOUNT: int = 100
## Lethal hit used to clear the field when skipping a wave.
const SKIP_DAMAGE: int = 1000000

var _shortcuts: Dictionary = {}  # Key -> Callable

@onready var _panel: PanelContainer = %Panel
@onready var _actions: VBoxContainer = %Actions
@onready var _status: Label = %Status


func _ready() -> void:
	_register_actions()


func _register_actions() -> void:
	add_action("+%d oro" % GOLD_AMOUNT, KEY_F2, _add_gold)
	add_action("Pasar oleada", KEY_F3, _skip_wave)
	add_action("Menú principal", KEY_F10, _back_to_menu)


## Adds a button "label [key]" that calls `action` (returns a status text).
func add_action(label: String, key: Key, action: Callable) -> void:
	var button := Button.new()
	button.text = "%s  [%s]" % [label, OS.get_keycode_string(key)]
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.theme_type_variation = &"DebugButton"
	button.pressed.connect(_run.bind(action))
	_actions.add_child(button)
	_shortcuts[key] = action


func _unhandled_key_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == TOGGLE_KEY:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()
	elif _shortcuts.has(key_event.keycode):
		get_viewport().set_input_as_handled()
		_run(_shortcuts[key_event.keycode])


func _run(action: Callable) -> void:
	var message: String = action.call()
	if not message.is_empty():
		_status.text = message


func _add_gold() -> String:
	var game_state: Node = get_node("/root/GameState")
	game_state.call(&"add_loot", GOLD_AMOUNT, 0)
	return "+%d oro (total %d)" % [GOLD_AMOUNT, game_state.get(&"money")]


## Ends the current wave as if it were cleared (the reward follows as usual).
func _skip_wave() -> String:
	var spawner: WaveSpawner = _find_spawner(get_tree().current_scene)
	if spawner == null:
		return "No hay WaveSpawner en esta escena"
	if not spawner.is_running:
		return "No hay oleada en curso"
	if spawner.has_method(&"finish_wave"):
		spawner.call(&"finish_wave")
	else:
		# Until WaveSpawner.finish_wave() exists: drop what is still to come,
		# then kill what is on the field.
		spawner.set(&"_pending_squads", 0)
		spawner.set(&"_boss_pending", false)
		spawner.set_process(false)
		spawner.damage_all_enemies(SKIP_DAMAGE, true, true)
		spawner.call(&"_check_cleared")
	return "Oleada terminada"


func _back_to_menu() -> String:
	get_node("/root/Game").call(&"change_screen", "main_menu")
	return ""


func _find_spawner(node: Node) -> WaveSpawner:
	if node == null:
		return null
	if node is WaveSpawner:
		return node as WaveSpawner
	for child: Node in node.get_children():
		var found: WaveSpawner = _find_spawner(child)
		if found != null:
			return found
	return null
