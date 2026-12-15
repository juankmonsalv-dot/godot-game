class_name DifficultyToggles
extends RefCounted
## Switches for the difficulty experiments of issue #63, set from the main menu
## and saved to user://difficulty.cfg. Off = the game plays as before.
## - predictive_aim: shooters may aim where the ship is going (WaveData.enemy_predictive_chance).
## - projectile_scaling: enemy bullets fly faster and shooters fire more often on later floors
##   (WaveData.enemy_projectile_speed_multiplier and enemy_fire_rate_multiplier).

const FILE_PATH: String = "user://difficulty.cfg"
const SECTION: String = "difficulty"

static var predictive_aim: bool = false
static var projectile_scaling: bool = false
static var _loaded: bool = false


## Reads the saved switches once (later calls do nothing).
static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var config := ConfigFile.new()
	if config.load(FILE_PATH) != OK:
		return
	predictive_aim = bool(config.get_value(SECTION, "predictive_aim", predictive_aim))
	projectile_scaling = bool(config.get_value(SECTION, "projectile_scaling", projectile_scaling))


static func set_predictive_aim(enabled: bool) -> void:
	predictive_aim = enabled
	_save()


static func set_projectile_scaling(enabled: bool) -> void:
	projectile_scaling = enabled
	_save()


static func _save() -> void:
	_loaded = true
	var config := ConfigFile.new()
	config.set_value(SECTION, "predictive_aim", predictive_aim)
	config.set_value(SECTION, "projectile_scaling", projectile_scaling)
	var error: Error = config.save(FILE_PATH)
	if error != OK:
		push_warning("DifficultyToggles: could not save (%s)" % error_string(error))
