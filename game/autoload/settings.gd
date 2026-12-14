extends Node
## Player options: master volume and fullscreen. Applied at startup and saved
## to user://settings.cfg. Contract: docs/architecture/contracts.md

signal settings_changed()

const FILE_PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
const MASTER_BUS: int = 0

## 0.0 (muted) to 1.0.
var master_volume: float = 0.8
var fullscreen: bool = false


func _ready() -> void:
	load_settings()
	_apply()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	settings_changed.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_fullscreen()
	settings_changed.emit()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, "master_volume", master_volume)
	config.set_value(SECTION, "fullscreen", fullscreen)
	var error: Error = config.save(FILE_PATH)
	if error != OK:
		push_warning("Settings: could not save (%s)" % error_string(error))


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(FILE_PATH) != OK:
		return
	master_volume = clampf(float(config.get_value(SECTION, "master_volume", master_volume)), 0.0, 1.0)
	fullscreen = bool(config.get_value(SECTION, "fullscreen", fullscreen))


func _apply() -> void:
	_apply_volume()
	_apply_fullscreen()


func _apply_volume() -> void:
	AudioServer.set_bus_mute(MASTER_BUS, master_volume <= 0.0)
	AudioServer.set_bus_volume_db(MASTER_BUS, linear_to_db(maxf(master_volume, 0.0001)))


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	if fullscreen:
		mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(mode)
