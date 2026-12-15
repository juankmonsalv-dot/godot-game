extends Control
## Main menu, the project's main scene: Play, Options, Quit and a Test button.
## Test opens the scene in res://tests/test_launch/test_launch.tres with the
## debug panel (Game.start_test()). With no scene set it shows a warning.
## Two switches turn on the difficulty experiments (DifficultyToggles, issue #63).

const TOAST_TIME: float = 2.5

@onready var _play_button: Button = %PlayButton
@onready var _options_button: Button = %OptionsButton
@onready var _quit_button: Button = %QuitButton
@onready var _test_button: Button = %TestButton
@onready var _test_note: Label = %TestNote
@onready var _toast: Label = %Toast
@onready var _predictive_aim_check: CheckButton = %PredictiveAimCheck
@onready var _projectile_scaling_check: CheckButton = %ProjectileScalingCheck
@onready var _options_menu: OptionsMenu = $OptionsMenu

var _toast_tween: Tween


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_options_button.pressed.connect(_on_options_pressed)
	_quit_button.pressed.connect(Game.quit)
	_test_button.pressed.connect(_on_test_pressed)
	DifficultyToggles.ensure_loaded()
	_predictive_aim_check.button_pressed = DifficultyToggles.predictive_aim
	_projectile_scaling_check.button_pressed = DifficultyToggles.projectile_scaling
	_predictive_aim_check.toggled.connect(DifficultyToggles.set_predictive_aim)
	_projectile_scaling_check.toggled.connect(DifficultyToggles.set_projectile_scaling)
	_options_menu.closed.connect(_options_button.grab_focus)
	_toast.modulate.a = 0.0
	_refresh_test_button()
	_play_button.grab_focus()
	# Entry animation once the containers have placed the buttons.
	var buttons: Array[Control] = [_play_button, _options_button, _quit_button,
			_predictive_aim_check, _projectile_scaling_check, _test_button]
	NeonUi.stagger_in.call_deferred(buttons)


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
	Game.change_screen("run")


func _on_options_pressed() -> void:
	_options_menu.open()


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
