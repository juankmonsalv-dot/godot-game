class_name OptionsMenu
extends Control
## Options overlay: volumes (master, music, effects) and fullscreen. Changes apply at once
## through the Settings autoload and are saved when the menu closes.
## Works while the game is paused, so a pause menu can reuse it.
## Settings is reached by path: class_name scripts compile before autoloads.

signal closed()

@onready var _settings: Node = get_node("/root/Settings")
@onready var _volume_slider: HSlider = %VolumeSlider
@onready var _volume_value: Label = %VolumeValue
@onready var _music_slider: HSlider = %MusicSlider
@onready var _music_value: Label = %MusicValue
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _sfx_value: Label = %SfxValue
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	hide()
	_volume_slider.value_changed.connect(_on_volume_changed)
	_music_slider.value_changed.connect(_on_music_changed)
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_back_button.pressed.connect(close)


func open() -> void:
	_volume_slider.set_value_no_signal(roundf(float(_settings.get(&"master_volume")) * 100.0))
	_music_slider.set_value_no_signal(roundf(float(_settings.get(&"music_volume")) * 100.0))
	_sfx_slider.set_value_no_signal(roundf(float(_settings.get(&"sfx_volume")) * 100.0))
	_fullscreen_check.set_pressed_no_signal(bool(_settings.get(&"fullscreen")))
	_update_volume_label()
	show()
	_volume_slider.grab_focus()


func close() -> void:
	if not visible:
		return
	_settings.call(&"save_settings")
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _on_volume_changed(value: float) -> void:
	_settings.call(&"set_master_volume", value / 100.0)
	_update_volume_label()


func _on_music_changed(value: float) -> void:
	_settings.call(&"set_music_volume", value / 100.0)
	_update_volume_label()


func _on_sfx_changed(value: float) -> void:
	_settings.call(&"set_sfx_volume", value / 100.0)
	_update_volume_label()


func _on_fullscreen_toggled(enabled: bool) -> void:
	_settings.call(&"set_fullscreen", enabled)


func _update_volume_label() -> void:
	_volume_value.text = "%d%%" % int(_volume_slider.value)
	_music_value.text = "%d%%" % int(_music_slider.value)
	_sfx_value.text = "%d%%" % int(_sfx_slider.value)
