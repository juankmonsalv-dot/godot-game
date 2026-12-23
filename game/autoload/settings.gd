extends Node
## Player options: volumes (master, music, effects) and fullscreen. Applied at startup and saved
## to user://settings.cfg. Contract: docs/architecture/contracts/core.md

signal settings_changed()

const FILE_PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
const MASTER_BUS: int = 0
## Buses created by the Audio autoload. "Effects" drives SFX and UI.
const MUSIC_BUS: StringName = &"Music"
const EFFECT_BUSES: Array[StringName] = [&"SFX", &"UI"]

## 0.0 (muted) to 1.0.
var master_volume: float = 0.8
var music_volume: float = 0.7
var sfx_volume: float = 0.9
var fullscreen: bool = false


func _ready() -> void:
	load_settings()
	_apply()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	settings_changed.emit()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	settings_changed.emit()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	settings_changed.emit()


## Applies every volume again (the Audio autoload calls it after creating
## its buses, which happens after this autoload starts).
func apply_volumes() -> void:
	_apply_volume()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_fullscreen()
	settings_changed.emit()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, "master_volume", master_volume)
	config.set_value(SECTION, "music_volume", music_volume)
	config.set_value(SECTION, "sfx_volume", sfx_volume)
	config.set_value(SECTION, "fullscreen", fullscreen)
	var error: Error = config.save(FILE_PATH)
	if error != OK:
		push_warning("Settings: could not save (%s)" % error_string(error))


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(FILE_PATH) != OK:
		return
	master_volume = clampf(float(config.get_value(SECTION, "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value(SECTION, "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value(SECTION, "sfx_volume", sfx_volume)), 0.0, 1.0)
	fullscreen = bool(config.get_value(SECTION, "fullscreen", fullscreen))


func _apply() -> void:
	_apply_volume()
	_apply_fullscreen()


func _apply_volume() -> void:
	_set_bus_volume(MASTER_BUS, master_volume)
	_set_bus_volume(AudioServer.get_bus_index(MUSIC_BUS), music_volume)
	for bus_name: StringName in EFFECT_BUSES:
		_set_bus_volume(AudioServer.get_bus_index(bus_name), sfx_volume)


static func _set_bus_volume(bus: int, volume: float) -> void:
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("android"):
		return  # the Android app is always fullscreen (export preset)
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	if fullscreen:
		mode = DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(mode)
