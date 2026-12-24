class_name EchoVault
extends RefCounted
## The Echoes waiting in the profile (one per ship, the strongest) and the
## bosses made from them. `profile` = the Profile autoload; null = no Echoes.
##     if EchoVault.has_echo(profile):
##         wave.boss = EchoVault.roll_boss(profile, rng, 2.0)
## Contract: docs/architecture/contracts/meta.md

const BOSS_PATH: String = "res://data/bosses/ship_echo.tres"


static func has_echo(profile: Node) -> bool:
	return not get_echoes(profile).is_empty()


static func get_echoes(profile: Node) -> Array[EchoBuild]:
	var builds: Array[EchoBuild] = []
	if profile == null:
		return builds
	for dict: Variant in profile.call(&"get_echoes"):
		var build: EchoBuild = EchoBuild.from_dict(dict) if dict is Dictionary else null
		if build != null:
			builds.append(build)
	return builds


## Keeps the build as its ship's Echo unless a stronger one is already waiting.
static func save_echo(profile: Node, build: EchoBuild) -> bool:
	if profile == null or build == null or build.ship_id == &"":
		return false
	var builds: Array[EchoBuild] = get_echoes(profile)
	for i: int in range(builds.size() - 1, -1, -1):
		if builds[i].ship_id == build.ship_id:
			if builds[i].get_power() > build.get_power():
				return false
			builds.remove_at(i)
	builds.append(build)
	_store(profile, builds)
	return true


## A beaten Echo rests: that ship needs another win to leave a new one.
static func remove_echo(profile: Node, ship_id: StringName) -> void:
	if profile == null:
		return
	var builds: Array[EchoBuild] = get_echoes(profile)
	_store(profile, builds.filter(func(build: EchoBuild) -> bool: return build.ship_id != ship_id))


## The boss that fights with `build`; the stronger the build, the more health.
static func make_boss(build: EchoBuild, health_multiplier: float = 1.0) -> EchoBossData:
	var data: EchoBossData = (load(BOSS_PATH) as EchoBossData).duplicate() as EchoBossData
	data.build = build
	data.display_name = "Eco de %s · Potencia %d" % [build.ship_name, build.get_level()]
	data.max_health = roundi(float(data.get_health_for(build)) * health_multiplier)
	return data


## One of the saved Echoes as a boss, or null when there is none.
static func roll_boss(profile: Node, rng: RandomNumberGenerator, health_multiplier: float = 1.0) -> EchoBossData:
	var builds: Array[EchoBuild] = get_echoes(profile)
	if builds.is_empty():
		return null
	return make_boss(builds[rng.randi() % builds.size()], health_multiplier)


static func _store(profile: Node, builds: Array[EchoBuild]) -> void:
	profile.call(&"set_echoes", builds.map(func(build: EchoBuild) -> Dictionary: return build.to_dict()))
	profile.call(&"save_profile")
