extends Control
## Main menu, the project's main scene, drawn as a route map (Juan picked it,
## 2026-12-17): Play is the jump portal in the middle, Options, Test, Quit
## and the Codex (CodexScreen) are stations around it. Each place is a plain Button (keyboard, mouse
## and touch); MenuMap draws the map around them.
## Test opens the scene in res://tests/test_launch/test_launch.tres with the
## debug panel (Game.start_test()). With no scene set it shows a warning.

const MenuFrame := preload("res://ui/menus/main_menu/menu_frame.gd")
const TOAST_TIME: float = 2.5

## Boss keys found so far, shown top left (normal items never show here).
@export var stage_keys: StageKeyCatalog = preload("res://data/meta/stage_keys.tres")

@onready var _play_button: Button = %PlayButton
@onready var _options_button: Button = %OptionsButton
@onready var _quit_button: Button = %QuitButton
@onready var _test_button: Button = %TestButton
@onready var _codex_button: Button = %CodexButton
@onready var _test_note: Label = %TestNote
@onready var _toast: Label = %Toast
@onready var _options_menu: OptionsMenu = $OptionsMenu
@onready var _map: MenuMap = $Map

var _toast_tween: Tween
var _codex: CodexScreen
var _leaving: bool = false


func _ready() -> void:
	theme = theme.duplicate()
	theme.default_font = NeonUi.PIXEL_FONT
	($Backdrop as PixelBackdrop).show_scene(&"ocean_world")
	_play_button.pressed.connect(_on_play_pressed)
	_options_button.pressed.connect(_on_options_pressed)
	_quit_button.pressed.connect(Game.quit)
	_test_button.pressed.connect(_on_test_pressed)
	_options_menu.closed.connect(_options_button.grab_focus)
	_codex_button.pressed.connect(_on_codex_pressed)
	var colors: Array[Color] = _map.beacon_colors
	var buttons: Array[Button] = [_play_button, _options_button, _test_button, _quit_button, _codex_button]
	for i: int in buttons.size():
		_style_place(buttons[i], colors[i])
	_toast.modulate.a = 0.0
	_refresh_test_button()
	_add_key_shelf()
	var missions := MissionPanel.new()
	add_child(missions)
	for panel: Control in [get_node_or_null(^"KeyShelf"), missions]:
		if panel != null:
			var frame := MenuFrame.new(panel, Color(1.0, 0.76, 0.3) if panel != missions else MissionPanel.CYAN)
			add_child(frame)
			move_child(frame, panel.get_index())
	add_child(UpdateNotice.new())
	_play_button.grab_focus()
	var labels: Array[Control] = []
	labels.assign(buttons)
	NeonUi.stagger_in.call_deferred(labels)


## Places are text only: the map draws the gate and stations above the text.
func _style_place(button: Button, color: Color) -> void:
	# Every state keeps the scene's text-only box (its margins put the text
	# under the gate or station); focus shows on the map, not as a frame.
	var box: StyleBox = button.get_theme_stylebox(&"normal")
	for state: StringName in [&"hover", &"pressed", &"disabled", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, box)
	button.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	var bright: Color = color.lightened(0.45)
	button.add_theme_color_override(&"font_color", Color(color, 0.85))
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(state, bright)
	button.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	button.add_theme_constant_override(&"outline_size", 8)


## Top-left shelf with every boss key: found ones lit with their name, the
## rest dim with a padlock.
func _add_key_shelf() -> void:
	if stage_keys == null or stage_keys.keys.is_empty():
		return
	var profile: Node = get_node_or_null(^"/root/Profile")
	var shelf := VBoxContainer.new()
	shelf.name = "KeyShelf"
	shelf.position = Vector2(36.0, 30.0)
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shelf)
	var title := Label.new()
	title.text = "CLAVES"
	title.add_theme_font_size_override(&"font_size", 18)
	title.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.55))
	shelf.add_child(title)
	for key: StageKeyData in stage_keys.keys:
		var found: bool = stage_keys.has_key(profile, key)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shelf.add_child(row)
		var icon := KeyIcon.new()
		icon.color = key.color
		icon.locked = not found
		icon.custom_minimum_size = Vector2(36.0, 36.0)
		row.add_child(icon)
		var label := Label.new()
		label.text = key.display_name if found else "??? · etapa %d" % key.opens_stage
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.add_theme_font_size_override(&"font_size", 18)
		label.add_theme_color_override(&"font_color", key.color if found else Color(1, 1, 1, 0.35))
		label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override(&"outline_size", 4)
		row.add_child(label)


func _refresh_test_button() -> void:
	var config: TestLaunchConfig = Game.test_config
	_test_button.text = "Test"
	_test_note.text = "Sin prueba configurada"
	if config == null:
		return
	if not config.button_text.is_empty():
		_test_button.text = config.button_text
	var path: String = Game.get_test_scene_path()
	if path.is_empty():
		return
	_test_note.text = config.note if not config.note.is_empty() else path.get_file()


func _on_play_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	# The ship dives into the portal, then the ship selection opens.
	await _map.dive_into_portal()
	Game.change_screen("ship_select")


func _on_options_pressed() -> void:
	_options_menu.open()


func _on_codex_pressed() -> void:
	if _codex == null:
		_codex = CodexScreen.new()
		_codex.name = "CodexScreen"
		add_child(_codex)
		_codex.closed.connect(_codex_button.grab_focus)
	_codex.open()


func _on_test_pressed() -> void:
	var path: String = Game.get_test_scene_path()
	if path.is_empty():
		show_toast("No hay ninguna prueba configurada.\nEdita tests/test_launch/test_launch.tres")
	elif not Game.start_test():
		show_toast("No se encuentra la escena de prueba:\n%s" % path)


func show_toast(message: String) -> void:
	_toast.text = message
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(TOAST_TIME)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func is_toast_visible() -> bool:
	return _toast.modulate.a > 0.0
