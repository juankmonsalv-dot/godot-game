class_name PauseMenu
extends CanvasLayer
## Esc during a run: pauses and offers Continue, Options and Main menu.
## Keeps the pause state it found (the reward screen pauses too), so closing
## it over the reward does not unpause the game. The run turns it off with
## `enabled = false` once the ship is destroyed.

signal opened()
signal closed()

var enabled: bool = true
var is_open: bool = false

var _was_paused: bool = false

@onready var _root: Control = %Root
@onready var _continue_button: Button = %ContinueButton
@onready var _options_button: Button = %OptionsButton
@onready var _menu_button: Button = %MenuButton
@onready var _options_menu: OptionsMenu = %OptionsMenu


func _ready() -> void:
	_root.hide()
	_continue_button.pressed.connect(close)
	_options_button.pressed.connect(_options_menu.open)
	_options_menu.closed.connect(_options_button.grab_focus)
	_menu_button.pressed.connect(_on_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if is_open:
		get_viewport().set_input_as_handled()
		close()
	elif enabled:
		get_viewport().set_input_as_handled()
		open()


func open() -> void:
	if is_open or not enabled:
		return
	is_open = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	_root.show()
	_continue_button.grab_focus()
	var buttons: Array[Control] = [_continue_button, _options_button, _menu_button]
	NeonUi.stagger_in(buttons)
	opened.emit()


func close() -> void:
	if not is_open:
		return
	_options_menu.close()
	is_open = false
	_root.hide()
	get_tree().paused = _was_paused
	closed.emit()


func _on_menu_pressed() -> void:
	# Game is reached by path: class_name scripts compile before autoloads.
	get_node("/root/Game").call(&"change_screen", "main_menu")
