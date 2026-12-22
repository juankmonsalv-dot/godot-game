extends Control
## Main menu, the project's main scene, drawn as a route map (Juan picked it,
## 2026-12-17): Play is the jump portal in the middle, Options, Test and Quit
## are beacons near the edges, and so is the Codex (CodexScreen). Each place is a plain Button (keyboard, mouse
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
	$Backdrop.show_scene(MenuMap.SCENES[MenuMap.look])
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
	_layout_look(buttons)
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
	_play_button.grab_focus()
	var labels: Array[Control] = []
	labels.assign(buttons)
	NeonUi.stagger_in.call_deferred(labels)


## Moves the logo and the places to where the look wants them.
func _layout_look(buttons: Array[Button]) -> void:
	var logo: TextureRect = $Logo
	var list: bool = MenuMap.look == MenuMap.Look.GATE
	if list:
		logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		logo.position = Vector2(48.0, 24.0)
		logo.size = Vector2(720.0, 260.0)
	elif MenuMap.look == MenuMap.Look.TABLE:
		logo.scale = Vector2.ONE * 0.8
		logo.position += Vector2(72.0, 66.0)
	move_child(logo, _map.get_index())
	for i: int in buttons.size():
		var button: Button = buttons[i]
		var center: Vector2 = MenuMap.CENTERS[MenuMap.look][i]
		button.anchor_left = center.x
		button.anchor_right = center.x
		button.anchor_top = center.y
		button.anchor_bottom = center.y
		var hint: Label = button.get_child(0) as Label if button.get_child_count() > 0 else null
		if not list:
			var down: float = (34.0 if i == 0 else 14.0) if MenuMap.look == MenuMap.Look.TABLE else (62.0 if i == 0 else 58.0)
			button.offset_top += down
			button.offset_bottom += down
			continue
		button.offset_left = -70.0
		button.offset_right = 480.0
		button.offset_top = -46.0
		button.offset_bottom = 46.0
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override(&"font_size", 46 if i == 0 else 38)
		var box := StyleBoxEmpty.new()
		box.content_margin_left = 142.0
		box.content_margin_bottom = 20.0 if hint != null else 0.0
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed"]:
			button.add_theme_stylebox_override(state, box)
		button.add_theme_stylebox_override(&"focus", _row_style(_map.beacon_colors[i]))
		if hint != null:
			hint.position = Vector2(142.0, 56.0)
			hint.size = Vector2(330.0, 24.0)
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			hint.autowrap_mode = TextServer.AUTOWRAP_OFF


func _row_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.darkened(0.75), 0.55)
	style.border_color = color
	style.border_width_left = 8
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.draw_center = true
	return style


## Places are text only: the map draws the portal and beacons above the text.
func _style_place(button: Button, color: Color) -> void:
	# Every state keeps the scene's text-only box (its margins put the text
	# under the portal or beacon); focus shows on the map, not as a frame.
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
	if MenuMap.look == MenuMap.Look.GATE:
		shelf.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		shelf.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		shelf.grow_vertical = Control.GROW_DIRECTION_BEGIN
		shelf.offset_right = -36.0
		shelf.offset_bottom = -30.0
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


## Temporary, until Juan picks a look (issue #194): 1, 2 and 3 switch between them.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode >= KEY_1 and key.keycode <= KEY_3:
		MenuMap.look = (key.keycode - KEY_1) as MenuMap.Look
		get_tree().reload_current_scene.call_deferred()
